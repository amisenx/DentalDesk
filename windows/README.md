# DentalDesk for Windows

Install DentalDesk by running `Application-Setup.exe`. It is an Inno Setup wizard for 64-bit Windows 10 or newer.

The wizard copies the desktop application, the clinic server, and Java 17 into `C:\Program Files\DentalDesk`. It adds a Start menu shortcut and, if you leave the option selected, a desktop shortcut. Clinic records are stored in `%LOCALAPPDATA%\DentalDesk`. Uninstall from Apps & features, or from the Start menu entry "Uninstall DentalDesk". Uninstalling leaves the clinic data in place.

No separate JDK, database server, or development tools are required.

## Build Application-Setup.exe

GitHub Actions builds `Application-Setup.exe` on `windows-latest` with Flutter, Temurin 17, and Inno Setup (freeware from jrsoftware.org, installed with Chocolatey). Download it from the workflow artifacts or a tagged GitHub Release.

To build on a Windows machine, install:

- Flutter
- Visual Studio with the Desktop development with C++ workload
- Maven
- Inno Setup 6.3 or newer, from https://jrsoftware.org/isdl.php

From the project root:

```powershell
powershell -ExecutionPolicy Bypass -File packaging\windows\build-installer.ps1
```

The script writes `windows\Application-Setup.exe`.

## نصب

فایل `Application-Setup.exe` را اجرا کنید و مراحل نصب را تا پایان دنبال کنید. پس از نصب، DentalDesk را از منوی Start باز کنید. اطلاعات مطب در `%LOCALAPPDATA%\DentalDesk` ذخیره می‌شود.
