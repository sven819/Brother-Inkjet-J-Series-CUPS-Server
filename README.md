# Brother Inkjet J Series CUPS Server

A Docker image that turns a legacy Brother inkjet printer (DCP-J / MFC-J series)
into a network print server using CUPS. Brother's official Linux driver for your
model is downloaded, verified (SHA-256) and installed automatically on first start.
The printer is shared over IPP and, where the host network allows it, announced
via Bonjour/mDNS.

Only printing is supported, not scanning.

## Quick start

```sh
cp .env.example .env      # set PRINTER_IP and PRINTER_MODEL
docker compose up -d
```

Open the CUPS web interface at <http://localhost:8631> and print a test page:

```sh
docker compose exec cups lp -d Brother-DCP-J515W /usr/share/cups/data/testprint
```

Add the printer on a client via IPP:
`ipp://<docker-host>:8631/printers/<PRINTER_NAME>`

Prebuilt images are published to `ghcr.io/sven819/brother-dcp-w515j-cups` by
GitHub Actions.

## Configuration

| Variable | Required | Default | Description |
| --- | --- | --- | --- |
| `PRINTER_IP` | yes | – | IP address or hostname of the printer |
| `PRINTER_MODEL` | yes | – | Model from the list below, e.g. `DCP-J515W` (case-insensitive, dashes optional) |
| `PRINTER_NAME` | no | `Brother-<MODEL>` | Name of the CUPS queue |
| `PRINTER_PORT` | no | `9100` | Raw print (JetDirect) port of the printer |
| `PAPER_SIZE` | no | `A4` | Default paper size, applied when the queue is first created |
| `ADMIN_PASSWORD` | no | – | Enables admin login (and remote administration) in the CUPS web interface. Without it, the web interface is read-only |
| `ADMIN_USER` | no | `admin` | Username for the admin login |
| `ENABLE_AVAHI` | no | `1` | Set to `0` to disable the Bonjour/mDNS announcement |

When `ADMIN_PASSWORD` is set, sign in to the CUPS administration page at
`http://<docker-host>:8631/admin` with `ADMIN_USER` (default `admin`) and that
password. Keep this HTTP port on a trusted network; it is not encrypted with
TLS by default.

Queue settings changed in the CUPS web interface are kept in the `cups-config`
volume. The drivers are downloaded from brother.com on container start; to bake
one into the image instead, build with `--build-arg PRINTER_MODEL=DCP-J515W`.

## Supported models

These models use the same driver layout (Brother LPR + CUPS wrapper packages).
`DCP-J515W` has been tested on real hardware; the others are installed by the
same mechanism but are untested.

**DCP:** `DCP-J100`, `DCP-J105`, `DCP-J125`, `DCP-J132W`, `DCP-J140W`, `DCP-J152W`, `DCP-J172W`, `DCP-J315W`, `DCP-J4110DW`, `DCP-J515W`, `DCP-J525W`, `DCP-J552DW`, `DCP-J715W`, `DCP-J725DW`, `DCP-J752DW`, `DCP-J925DW`

**MFC:** `MFC-J220`, `MFC-J2310`, `MFC-J245`, `MFC-J2510`, `MFC-J265W`, `MFC-J270W`, `MFC-J280W`, `MFC-J285DW`, `MFC-J3520`, `MFC-J3720`, `MFC-J410`, `MFC-J410W`, `MFC-J415W`, `MFC-J425W`, `MFC-J430W`, `MFC-J4310DW`, `MFC-J432W`, `MFC-J435W`, `MFC-J4410DW`, `MFC-J450DW`, `MFC-J4510DW`, `MFC-J4610DW`, `MFC-J470DW`, `MFC-J4710DW`, `MFC-J475DW`, `MFC-J5910DW`, `MFC-J615W`, `MFC-J625DW`, `MFC-J630W`, `MFC-J650DW`, `MFC-J6510DW`, `MFC-J6520DW`, `MFC-J6710DW`, `MFC-J6720DW`, `MFC-J6910DW`, `MFC-J6920DW`, `MFC-J825DW`, `MFC-J835DW`, `MFC-J870DW`, `MFC-J875DW`

Other Brother models may work if you add them to [models.txt](models.txt) (id,
display name, wrapper package, LPR package, and their SHA-256 sums).

## Network and AirPrint

The CUPS port is published as `8631` without authentication. Only run it in a
trusted network.

Bonjour/AirPrint discovery needs the container to share the host's network:

- **Linux host:** `docker compose -f compose.yaml -f compose.linux.yaml up -d`
- **Docker Desktop (macOS/Windows):** mDNS cannot leave the VM. Add the printer
  to the host via IPP (`localhost:8631`) and enable the host's printer sharing,
  or add the IPP URL manually on each client.

iOS AirPrint requires URF/PDF capabilities that this driver-based queue does not
guarantee to advertise. macOS, Linux and Windows clients work over IPP.

## Platform notes

Brother's drivers are 32-bit x86 binaries, so the image is `linux/amd64`. On
Apple Silicon, Docker Desktop must run it through emulation (Rosetta or QEMU).

## License

The Brother drivers are proprietary/GPL software downloaded from brother.com at
runtime and are subject to Brother's licenses. They are not part of this repository.
