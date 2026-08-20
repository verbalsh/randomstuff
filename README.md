## File Browser (Ada 2012)

Terminal file browser for the current directory. Use **j** to move down, **k** to move up, and **q** to quit.

The top half of the screen lists files. The bottom half shows notes loaded from a companion file named `<filename>.ntf` (for example, `report.txt` uses `report.txt.ntf`).

### Build

Requires GNAT (Ada 2012):

```bash
gprbuild -P file_browser.gpr
./file_browser
```

Or without GPRbuild:

```bash
cd src
gnatmake file_browser.adb
../file_browser
```

### Demo notes

Sample note files are included for testing:

- `README.md.ntf`
- `sample.txt.ntf`

Run the browser from the repository root so it picks up those files.
