## File Browser (Ada 2012)

Terminal file browser for the current directory. Use **j** to move down, **k** to move up, and **q** to quit.

The top half of the screen lists files. The bottom half shows notes loaded from a companion file named `<basename>.ntf`, where `<basename>` is the selected file name without its extension (for example, `report.txt` uses `report.ntf`).

### Build

Requires GNAT with Ada 2012 support:

```bash
cd src
gnatmake-14 file_browser.adb
./file_browser
```

Or with GPRbuild (if `gnatbind` is on your PATH):

```bash
gprbuild -P file_browser.gpr
./src/file_browser
```

### Demo notes

Sample note files are included for testing:

- `README.ntf`
- `sample.ntf`

Run the browser from the repository root so it picks up those files.
