"""Windows-only QA launcher, never imported by the game.
Start minimized, place only our child HWND beyond the virtual desktop, verify its
rectangle, then render there without activation. No unrelated windows are touched.
"""
import argparse
import ctypes as c
from ctypes import wintypes as w
import subprocess
import time
from pathlib import Path

parser = argparse.ArgumentParser()
parser.add_argument('--exe', required=True)
parser.add_argument('--log', default='docs/visual-offscreen.log')
parser.add_argument('--seconds', type=int, default=240)
parser.add_argument('--scene', default='')
parser.add_argument('--arg', action='append', default=[])
parser.add_argument('--native', action='store_true')
opts = parser.parse_args()
root = Path(__file__).resolve().parents[2]
u = c.WinDLL('user32', use_last_error=True)
u.SetProcessDPIAware()  # HWND coordinates and sizes are physical pixels, not DPI-scaled.
CALLBACK = c.WINFUNCTYPE(w.BOOL, w.HWND, w.LPARAM)
u.GetWindowThreadProcessId.argtypes = [w.HWND, c.POINTER(w.DWORD)]
u.GetWindowRect.argtypes = [w.HWND, c.POINTER(w.RECT)]
u.IsWindowVisible.argtypes = [w.HWND]
u.IsIconic.argtypes = [w.HWND]
u.SetWindowPos.argtypes = [w.HWND, w.HWND, c.c_int, c.c_int, c.c_int, c.c_int, w.UINT]
class Placement(c.Structure):
    _fields_ = [('length', w.UINT), ('flags', w.UINT), ('showCmd', w.UINT), ('min', w.POINT), ('max', w.POINT), ('normal', w.RECT)]
u.GetWindowPlacement.argtypes = [w.HWND, c.POINTER(Placement)]
u.SetWindowPlacement.argtypes = [w.HWND, c.POINTER(Placement)]
si = subprocess.STARTUPINFO()
si.dwFlags |= subprocess.STARTF_USESHOWWINDOW
si.wShowWindow = 7  # SW_SHOWMINNOACTIVE, before its first visible frame
cmd = [opts.exe] + ([] if opts.native else ['--path', str(root)]) + ['--position', '10000,10000', '--resolution', '1600x900', '--audio-driver', 'Dummy', '--log-file', str(root / opts.log)]
if opts.scene:
    cmd.append(opts.scene)
cmd += ['--'] + (opts.arg or ['autotest'])
p = subprocess.Popen(cmd, cwd=Path(opts.exe).parent if opts.native else root, startupinfo=si)
try:
    hwnds = []
    @CALLBACK
    def collect(hwnd, _):
        pid = w.DWORD()
        u.GetWindowThreadProcessId(hwnd, c.byref(pid))
        if pid.value == p.pid and u.IsWindowVisible(hwnd):
            hwnds.append(hwnd)
        return True
    until = time.monotonic() + 30
    while not hwnds and time.monotonic() < until and p.poll() is None:
        u.EnumWindows(collect, 0)
        time.sleep(0.1)
    if not hwnds:
        raise RuntimeError('No owned HWND; refusing unverified visual run')
    hwnd = hwnds[0]
    placement = Placement()
    placement.length = c.sizeof(placement)
    if not u.GetWindowPlacement(hwnd, c.byref(placement)):
        raise c.WinError(c.get_last_error())
    placement.normal = w.RECT(10000, 10000, 11616, 10939)
    placement.showCmd = 4  # SW_SHOWNOACTIVATE at the verified off-screen position
    if not u.SetWindowPlacement(hwnd, c.byref(placement)):
        raise c.WinError(c.get_last_error())
    u.SetWindowPos(hwnd, None, 10000, 10000, 1616, 939, 0x0010 | 0x0004)  # NOACTIVATE | NOZORDER
    client = w.RECT()
    u.GetClientRect(hwnd, c.byref(client))
    u.SetWindowPos(hwnd, None, 10000, 10000, 1616 + 1600 - client.right, 939 + 900 - client.bottom, 0x0010 | 0x0004)
    rect = w.RECT()
    u.GetWindowRect(hwnd, c.byref(rect))
    print('OWNED_OFFSCREEN', p.pid, [rect.left, rect.top, rect.right, rect.bottom], flush=True)
    if rect.left < 10000 or rect.top < 10000:
        raise RuntimeError('Window was not off-screen; stopping child')
    rc = p.wait(timeout=opts.seconds)
    print('VISUAL_EXIT', rc, flush=True)
    log_path = root / opts.log
    if log_path.exists():
        errors = [s for s in log_path.read_text(encoding='utf-8', errors='replace').splitlines() if s.startswith(('ERROR:', 'SCRIPT ERROR:', 'SHADER ERROR:'))]
        if errors:
            print('REJECTED_RENDER_ERRORS', len(errors), errors[:12], flush=True)
            rc = rc or 3
    raise SystemExit(rc)
finally:
    if p.poll() is None:
        p.kill()
        p.wait()
