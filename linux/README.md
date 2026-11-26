# DentalDesk for Ubuntu and Debian

`application.deb` is the DentalDesk 1.0.0 installer for 64-bit Ubuntu and Debian. It contains the desktop application, the local clinic server, and Java 17. No separate JDK, database server, or development tools are required.

GitHub Actions builds this package on every push to `main`. Download it from the workflow artifacts, or from a tagged GitHub Release. To build locally:

```bash
bash packaging/build-deb.sh
```

## Install

From this directory:

```bash
sudo apt install ./application.deb
```

The package is installed under `/opt/dentaldesk`. A DentalDesk entry is added to the application menu, and the `dentaldesk` command is placed on the path.

## Start

Open DentalDesk from the application menu, or run:

```bash
dentaldesk
```

The first launch creates an empty clinic database for the current user.

## Clinic data

Records and attachments are stored in `~/.local/share/dentaldesk`, or in `$XDG_DATA_HOME/dentaldesk` when that variable is set. Server logs are in the `logs` folder there.

## Remove

From this directory:

```bash
sudo ./uninstall.sh
```

After installation, the same command is `sudo dentaldesk-uninstall`. Removing the package leaves the clinic data in the home directory.

## نصب

در همین پوشه:

```bash
sudo apt install ./application.deb
```

برنامه را از منوی برنامه‌ها باز کنید، یا دستور `dentaldesk` را اجرا کنید. اطلاعات مطب در `~/.local/share/dentaldesk` ذخیره می‌شود. برای حذف، `sudo ./uninstall.sh` را اجرا کنید. اطلاعات مطب پاک نمی‌شود.
