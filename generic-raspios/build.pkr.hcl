packer {
  required_plugins {
    arm-image = {
      version = "= 0.2.7"

      # NOTE: The source specified here omits the "packer-plugin-" prefix.
      # https://github.com/solo-io/packer-plugin-arm-image
      source = "github.com/solo-io/arm-image"
    }
  }
}

data "http" "github-keys" {
  url = "https://github.com/t-richards.keys"
}

# Packages we don't need for a generic headless server.
# See also: https://github.com/RPi-Distro/pi-gen
variable "remove_packages" {
  type = list(string)
  default = [
    "apt-listchanges",
    "avahi-daemon",
    "bluez-firmware",
    "bluez",
    "build-essential",
    "cifs-utils",
    "cloud-init",
    "cron-daemon-common",
    "cron",
    "dnsmasq-base",
    "dpkg-dev",
    "gcc-14-aarch64-linux-gnu",
    "gdb",
    "iw",
    "libbluetooth3",
    "libgpg-error0",
    "libgpiod3",
    "liblgpio1",
    "libmtp-runtime",
    "linux-headers-rpi-2712",
    "linux-headers-rpi-v8",
    "lua5.1",
    "luajit",
    "man-db",
    "manpages-dev",
    "manpages",
    "mkvtoolnix",
    "network-manager-l10n",
    "ntfs-3g",
    "p7zip-full",
    "polkitd",
    "ppp",
    "python3-gi",
    "python3-gpiozero",
    "python3-rich",
    "python3-smbus2",
    "python3-spidev",
    "python3-venv",
    "rpi-connect-lite",
    "rpi-keyboard-config",
    "rpi-keyboard-fw-update",
    "rpi-update",
    "rpi-usb-gadget",
    "rpicam-apps-lite",
    "shared-mime-info",
    "udisks2",
    "usb-modeswitch",
    "userconf-pi",
    "v4l-utils",
    "wireless-regdb",
    "wireless-tools",
    "wpasupplicant",
    "xauth",
    "xdg-user-dirs",
  ]
}

# "Raspberry Pi OS Lite" 64-bit.
# https://www.raspberrypi.com/software/operating-systems/#raspberry-pi-os-64-bit
# https://downloads.raspberrypi.com/raspios_lite_arm64/images/
source "arm-image" "raspios" {
  iso_url          = "https://downloads.raspberrypi.com/raspios_lite_arm64/images/raspios_lite_arm64-2026-06-19/2026-06-18-raspios-trixie-arm64-lite.img.xz"
  iso_checksum     = "sha256:acff736ca7945e3b305f07cda4abdb870910e12634991da69783611756e381b3"
  output_filename  = "generic-raspios.img"
  qemu_binary      = "/usr/bin/qemu-aarch64-static"
  disable_embedded = true
}

build {
  name = "generic-raspios"

  sources = [
    "source.arm-image.raspios"
  ]

  # don't pull in recommended or suggested packages.
  # https://manpages.debian.org/trixie/apt/apt.conf.5.en.html
  provisioner "file" {
    content     = <<-EOT
      APT::Install-Recommends "false";
      APT::Install-Suggests "false";
    EOT
    destination = "/etc/apt/apt.conf.d/99no-recommends"
  }

  # remove unnecessary packages.
  provisioner "shell" {
    inline = [
      "apt-get purge -y --auto-remove ${join(" ", var.remove_packages)}",
      "apt-get autoremove -y --purge"
    ]
  }

  # update packages.
  provisioner "shell" {
    inline = [
      "apt-get update",
      "apt-get upgrade -y",
    ]
  }

  # enable automatic upgrades.
  # https://wiki.debian.org/UnattendedUpgrades
  provisioner "shell" {
    inline = [
      "apt-get install -y unattended-upgrades",
      "echo unattended-upgrades unattended-upgrades/enable_auto_updates boolean true | debconf-set-selections",
      "sudo dpkg-reconfigure -f noninteractive unattended-upgrades",
    ]
  }

  # disable raspberry pi os configuration screen.
  # https://forums.raspberrypi.com/viewtopic.php?t=339340
  provisioner "shell" {
    inline = [
      # "systemctl disable userconfig",
      "systemctl enable getty@tty1",
    ]
  }

  # enable the default 'pi' user.
  provisioner "shell" {
    inline = [
      "/usr/sbin/usermod -s /bin/bash pi",
      "echo 'pi ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/010_pi-nopasswd",
      "chmod 0440 /etc/sudoers.d/010_pi-nopasswd",
      "rm -f /etc/ssh/sshd_config.d/rename_user.conf",
    ]
  }

  # enable ssh.
  provisioner "shell" {
    inline = [
      "install -d -o pi -g pi -m 0700 /home/pi/.ssh",
      "touch /boot/ssh"
    ]
  }

  # add public keys.
  provisioner "file" {
    content     = data.http.github-keys.body
    destination = "/home/pi/.ssh/authorized_keys"
  }

  # set permissions for the authorized keys;
  # disable password authentication.
  provisioner "shell" {
    inline = [
      "chown pi:pi /home/pi/.ssh/authorized_keys",
      "sed '/PasswordAuthentication/d' -i /etc/ssh/sshd_config",
      "echo >> /etc/ssh/sshd_config",
      "echo 'PasswordAuthentication no' >> /etc/ssh/sshd_config",
    ]
  }
}
