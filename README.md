# C64OS-FMRadio
RDA5807 -based FM Radio app for C64 OS.
Requires radio IC connected via I2C to pins which C64OS supports for I2c.
Default is SDA: PB2/E, SCL: PB3/F on userport.

![image](https://github.com/voutti/C64OS-FMRadio/blob/master/images/FMRadioApp.jpg)

## I2C Hardware Configuration

The configuration-aware I2C library reads three PETSCII characters from the C64 OS
system settings directory to select the port and SDA/SCL bits. See
[I2C Library Configuration](../C64OS-I2C-lib/doc/i2c-configuration.md) in the
separate C64OS-I2C-lib project for the format, wiring
examples, build and installation steps, defaults, and interrupt behavior.

Both tuner apps make I/O visible during library initialization and bus reset,
read, and write calls, then restore the previous memory banking. This prevents
userport CIA2 accesses from writing screen RAM when I/O was hidden. Restoration
preserves cassette GPIO changes in the upper CPU-port bits. Reset/read/write
calls mask IRQs and restore the caller's flags; initialization retains the
incoming IRQ state so the library can load its configuration through OS services.
No I2C library update is required for this app-side protection.

The banking regression test assembles the actual app with mocked OS/library
entry points. It checks all eight mappings, caller flags, arguments, return
values, cassette GPIO preservation, and deferred/missing-library initialization
for both tuner builds. Run it with 64tass and sim65:

```bash
for chip in 0 1; do
	64tass -I . -DTASM64=1 -DTMPASM=0 -DCHIP_TEA="$chip" -a -b \
		tests/i2c-banking.asm -o "/tmp/fm-radio-i2c-$chip"
	sim65 -x 20000000 "/tmp/fm-radio-i2c-$chip"
done
```

## Python Build Tools

The build requires Python 3 and uses the shared PETSCII converters in the `ccommon` submodule
(`ccommon/c64os/tools/`; fetch it with `git submodule update --init`). Helper paths are resolved relative to the build
script, not the terminal's current directory.

## CAR Archives

Each tuner build also creates a GENERAL CAR archive alongside its bundle files:

- `bundles/rda5807/fm-rda5807.car,prg`
- `bundles/tea5767/fm-tea5767.car,prg`

Build both variants without deploying to IDE64 or launching VICE:

```bash
./build.sh rda5807
./build.sh tea5767
```

Each command builds only the selected variant. Its archive contains a directory
named `FM Radio 5807` or `FM Radio 5767`, with `main.o` as PRG and `about.t`, `menu.m`, and
`icon.charset` as SEQ. Build directories, disk images, and host-side type suffixes
are not included. Archives use CAR format version 3 with a CRC32 checksum trailer.

CAR creation uses the implemented CLI in the `../../c64os-util` checkout relative
to this project's build script and requires Python 3.10 or newer. No installed
`car` command is needed. Set `C64OS_UTIL_DIR` to an absolute checkout path if the
tools live elsewhere. Builds create packages only by default. Use `--vice` to
deploy to IDE64 and launch VICE, or `--no-run` to deploy without launching VICE.

## C64 OS include files

This project does not vendor the full c64os-dev repository.

- Only `include/v1.09/os` is fetched when needed.
- Fetch is handled by `scripts/sync-c64os-os.sh`.
- The local override is reapplied from `overrides/c64os/v1.09/os/h/modules.h`.

`build.sh` only runs the fetch when `os/` is missing, so normal builds work offline once `os/` exists locally.

## Radio Transaction Scheduling

Radio button and preset actions are queued with their widget pointers and
executed in FIFO order by the draw-phase dispatcher. Each complete action,
including read-modify-write sequences and tune/seek waits, finishes before
another action or status poll starts. Timer messages only request polling;
pending polls are coalesced and serviced after queued actions.

Before each queued action, the dispatcher saves the radio state. If any I2C
step fails, it restores that state and redraws the controls, including any
checkboxes or preset radios already toggled by Toolkit. The communication error
is shown on the log line, and scan actions stop at the first failed step.
Successful actions retain their new state. This is a UI rollback, not a hardware
rollback: writes completed before a later failure may already have changed the
tuner.

The queue holds 15 pending actions. Additional actions are rejected with a
"Radio action queue full" status message. A busy guard prevents nested draw
callbacks from entering the dispatcher. This scheduling applies to both tuners;
it does not disable interrupts or protect against other software using the bus.

## Channel Monitoring

Settings > Monitor channel toggles periodic RSSI, stereo, and station-lock
monitoring. It starts enabled on each launch, with a native menu checkmark.
Toggling it shows "Monitor On" or "Monitor Off" on the log line. While disabled,
the last monitored values remain displayed and radio controls still work.
The application timer keeps running so log messages still clear automatically
after approximately 20 seconds. Only periodic radio reads are disabled.
The setting is not saved to the configuration file.
