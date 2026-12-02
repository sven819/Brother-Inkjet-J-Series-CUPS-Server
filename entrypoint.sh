#!/bin/bash
set -euo pipefail

: "${PRINTER_IP:?Set PRINTER_IP to the IP address or hostname of the printer}"
: "${PRINTER_MODEL:?Set PRINTER_MODEL, e.g. DCP-J515W (see README for the list)}"
PRINTER_PORT=${PRINTER_PORT:-9100}
PAPER_SIZE=${PAPER_SIZE:-A4}

install-driver "$PRINTER_MODEL"

if [ -n "${ADMIN_PASSWORD:-}" ]; then
    ADMIN_USER=${ADMIN_USER:-admin}
    id "$ADMIN_USER" >/dev/null 2>&1 || useradd -M -s /usr/sbin/nologin -G lpadmin "$ADMIN_USER"
    usermod -aG lpadmin "$ADMIN_USER"
    printf '%s:%s\n' "$ADMIN_USER" "$ADMIN_PASSWORD" | chpasswd

    if ! sed -n '/<Location \/admin>/,/<\/Location>/p' /etc/cups/cupsd.conf |
        grep -q 'AuthType Basic'; then
        sed -i '/<Location \/admin>/a\
  AuthType Basic\
  Require user @SYSTEM' /etc/cups/cupsd.conf
    fi
fi

id=$(printf '%s' "$PRINTER_MODEL" | tr 'A-Z' 'a-z' | tr -d ' -')
display=$(awk -v id="$id" '$1 == id {print $2}' /usr/share/brother-cups/models.txt)
PRINTER_NAME=${PRINTER_NAME:-Brother-$display}
ppd=/opt/brother/Printers/$id/cupswrapper/brother_${id}_printer_en.ppd

if [ "${ENABLE_AVAHI:-1}" = 1 ]; then
    mkdir -p /run/dbus
    rm -f /run/dbus/pid /run/avahi-daemon/pid
    dbus-daemon --system --fork
    avahi-daemon --daemonize --no-drop-root || echo "Avahi could not be started." >&2
fi

cupsd -f &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
trap 'exit 0' TERM INT

ready=0
for _ in $(seq 1 30); do
    # Checking the socket first prevents the CUPS client from auto-starting a second cupsd.
    if [ -S /run/cups/cups.sock ] && lpstat -r >/dev/null 2>&1; then
        ready=1
        break
    fi
    if ! kill -0 "$pid" 2>/dev/null; then
        echo "CUPS exited unexpectedly." >&2
        exit 1
    fi
    sleep 1
done

if [ "$ready" -ne 1 ]; then
    echo "CUPS was not ready after 30 seconds." >&2
    exit 1
fi

cupsctl --share-printers --remote-any

if [ -n "${ADMIN_PASSWORD:-}" ]; then
    cupsctl --remote-admin
    echo "Web interface admin login enabled for user '$ADMIN_USER'."
fi

# Options are only applied when the queue is created so that changes made
# in the CUPS web interface survive restarts.
new_queue=0
lpstat -v "$PRINTER_NAME" >/dev/null 2>&1 || new_queue=1

lpadmin -p "$PRINTER_NAME" -E \
    -v "socket://$PRINTER_IP:$PRINTER_PORT" \
    -P "$ppd" \
    -o printer-is-shared=true
if [ "$new_queue" = 1 ]; then
    lpadmin -p "$PRINTER_NAME" -o PageSize="$PAPER_SIZE" ||
        echo "Paper size '$PAPER_SIZE' is not supported by this model." >&2
fi
lpadmin -d "$PRINTER_NAME"

echo "Printer '$PRINTER_NAME' ($PRINTER_MODEL) -> socket://$PRINTER_IP:$PRINTER_PORT"
wait "$pid"
