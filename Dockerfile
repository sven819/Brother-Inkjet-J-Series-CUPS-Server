FROM debian:bookworm-slim

# Brother's legacy drivers are 32-bit x86 binaries.
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
       ca-certificates avahi-daemon cups cups-client cups-filters curl dbus file \
       ghostscript libc6-i386 psutils \
    && rm -rf /var/lib/apt/lists/* \
    && sed -i '/<Location \/>/,/<\/Location>/ s/Order allow,deny/Order allow,deny\n  Allow all/' /etc/cups/cupsd.conf \
    && printf '\nServerAlias *\n' >> /etc/cups/cupsd.conf

COPY models.txt /usr/share/brother-cups/models.txt
COPY install-driver /usr/local/bin/install-driver
COPY entrypoint.sh /usr/local/bin/entrypoint
RUN chmod 755 /usr/local/bin/install-driver /usr/local/bin/entrypoint

# Optionally bake a driver into the image (otherwise it is installed on first start).
ARG PRINTER_MODEL=""
RUN if [ -n "$PRINTER_MODEL" ]; then install-driver "$PRINTER_MODEL"; fi

EXPOSE 631
ENTRYPOINT ["/usr/local/bin/entrypoint"]
