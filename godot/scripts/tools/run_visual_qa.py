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
opts = parser.parse_args()
root = Path(__file__).resolve().parents[2]
u = c.WinDLL('user32', use_last_error=True)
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
cmd = [opts.exe, '--path', str(root), '--position', '10000,10000', '--audio-driver', 'Dummy', '--log-file', str(root / opts.log), '--', 'autotest']
p = subprocess.Popen(cmd, cwd=root, startupinfo=si)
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
    rect = w.RECT()
    u.GetWindowRect(hwnd, c.byref(rect))
    print('OWNED_OFFSCREEN', p.pid, [rect.left, rect.top, rect.right, rect.bottom], flush=True)
    if rect.left < 10000 or rect.top < 10000:
        raise RuntimeError('Window was not off-screen; stopping child')
    rc = p.wait(timeout=opts.seconds)
    print('VISUAL_EXIT', rc, flush=True)
    raise SystemExit(rc)
finally:
    if p.poll() is None:
        p.kill()
        p.wait()
