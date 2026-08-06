# Base images

This repository contains Packer templates for building Tom's custom OS images.

## Requirements

 - Packer `>= 1.16.0`
 - `qemu-user-static-binfmt` (for building ARM images on x86_64)

## Getting started

```sh-session
# Show usage
$ ./script/build --help
Usage: ./script/build [adguard|generic|tailscale]

# Example: Build tailscale image
$ ./script/build tailscale

<snip>

==> Wait completed after 3 minutes 32 seconds

==> Builds finished. The artifacts of successful builds are:
--> tailscale-raspios.arm-image.raspios: tailscale-raspios.img
```

## Notes

 - `adguard-raspios`: A Raspberry Pi OS Lite image with AdGuard Home pre-installed.
 - `generic-raspios`: A plain Raspberry Pi OS Lite image with no additional services.
 - `tailscale-raspios`: A Raspberry Pi OS Lite image with Tailscale pre-installed.

## License

Copyright (c) 2026 Tom Richards. All rights reserved.
