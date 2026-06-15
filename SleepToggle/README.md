# NoSleepBar

Tiny macOS menu bar app for toggling:

```sh
sudo pmset -a disablesleep 1
sudo pmset -a disablesleep 0
```

The menu bar icon always shows the current state:

- `Zzz` means sleep is allowed (`SleepDisabled` is `0`).
- Gem means sleep is disabled (`SleepDisabled` is `1`).
- Question icon means the app could not parse `pmset -g`.

The app refreshes from `pmset -g` every 5 seconds and whenever you open its menu.

## Build

```sh
./build.sh
```

The app bundle is created at:

```text
dist/NoSleepBar.app
```

## Use

Open `dist/NoSleepBar.app`. Click the menu bar item, then choose:

- `Disable Sleep` to set `disablesleep 1`.
- `Allow Sleep` to set `disablesleep 0`.

macOS will show an admin prompt when changing the setting. Reading the current state does not require admin privileges.

## Passwordless Toggles

NoSleepBar first tries:

```sh
sudo -n /usr/bin/pmset -a disablesleep 1
sudo -n /usr/bin/pmset -a disablesleep 0
```

If that is not allowed, it falls back to the macOS admin prompt.

To allow passwordless toggles, run:

```sh
./install-passwordless-toggle.sh
```

This installs a narrow sudoers rule for your current user and only these exact commands:

```text
/usr/bin/pmset -a disablesleep 0
/usr/bin/pmset -a disablesleep 1
```

To remove the rule later:

```sh
./uninstall-passwordless-toggle.sh
```

Other possible approaches:

- A privileged launch daemon or SMJobBless helper is the most app-like production design, with one admin install and no prompt per toggle. It is more code and usually wants signing/notarization discipline.
- `caffeinate` avoids passwords, but it does not reliably replace `pmset disablesleep` for the close-lid use case.
