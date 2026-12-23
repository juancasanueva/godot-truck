"""Offline checks for models/fetch.py: python3 tests/fetch.py (the network is faked)."""
import io, json, os, runpy, sys, tempfile, urllib.error, urllib.request

SCRIPT = os.environ.get("FETCH") or os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "models", "fetch.py")
SITE = "https://files.test/"
LISTING = {
    "hdri": {"2k": {f: {"url": f"{SITE}sky_2k.{f}"} for f in ("exr", "hdr")}},
    "tonemapped": {"url": SITE + "sky.jpg"},
}
failed = 0


def check(name, good):
    global failed
    failed += not good
    print("ok  " if good else "FAIL", name)


def fetch(out, *args, broken=False):
    """Runs the script once. Returns whether it reported success, and the files it left."""
    def urlopen(request, timeout=None):
        url = request.full_url
        if url.startswith(SITE):
            if broken:
                raise urllib.error.URLError("connection lost")
            return io.BytesIO(url.encode())
        return io.BytesIO(json.dumps(LISTING).encode())

    os.environ["OUT"] = out
    argv, real, stdout = sys.argv, urllib.request.urlopen, sys.stdout
    sys.argv, urllib.request.urlopen, sys.stdout = ["fetch.py", *args], urlopen, io.StringIO()
    try:
        runpy.run_path(SCRIPT)
        success = True
    except SystemExit as stop:
        success = not stop.code
    except urllib.error.URLError:
        success = False
    finally:
        sys.argv, urllib.request.urlopen, sys.stdout = argv, real, stdout
    folder = os.path.join(out, "sky")
    files = os.listdir(folder) if os.path.isdir(folder) else []
    return success, {name: os.path.getsize(os.path.join(folder, name)) for name in files}


for args, wanted in (((), "sky_2k.exr"), (("exr",), "sky_2k.exr"), (("hdr",), "sky_2k.hdr")):
    with tempfile.TemporaryDirectory() as out:
        success, files = fetch(out, "hdri", "sky", "2k", *args)
        check(f"format {args or 'left out'} downloads {wanted}", success and list(files) == [wanted])

with tempfile.TemporaryDirectory() as out:
    success, files = fetch(out, "hdri", "sky", "2k", "png")
    check("an unknown format is refused and downloads nothing", not success and not files)

with tempfile.TemporaryDirectory() as out:
    success, files = fetch(out, "hdri", "sky", "tone")
    check("the tone-mapped picture still downloads", success and list(files) == ["sky.jpg"])

with tempfile.TemporaryDirectory() as out:
    success, files = fetch(out, "hdri", "sky", "2k", broken=True)
    check("a lost connection is an error and leaves no file", not success and not files)
    success, files = fetch(out, "hdri", "sky", "2k")
    check("the next run downloads the whole file", success and files == {"sky_2k.exr": len(SITE + "sky_2k.exr")})

sys.exit(failed > 0)
