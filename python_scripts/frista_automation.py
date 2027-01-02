"""Automasi BPJS Sidik Jari (After.exe).

Fokus: proses cepat (tidak ada delay tetap yang panjang), window diaktifkan
via Win32, dan selesai/keluar dilaporkan lewat exit code.
"""

import ctypes
import ctypes.wintypes as wintypes
import os
import subprocess
import sys
import time

try:
    import mysql.connector
    from mysql.connector import Error
except Exception:
    mysql = None

    class Error(Exception):
        pass

import psutil
import pyautogui

pyautogui.FAILSAFE = False

DB_CONFIG = {
    "host": "10.30.0.15",
    "database": "sakina_pasien2",
    "user": "user_stg",
    "password": "12344321",
}

FRISTA_PATH = r"C:\frista\Frista.exe"
AFTER_PATH = (
    r"C:\Program Files (x86)\BPJS Kesehatan"
    r"\Aplikasi Sidik Jari BPJS Kesehatan\After.exe"
)

AFTER_PROCESS_NAME = "After.exe"
FRISTA_PROCESS_NAME = "Frista.exe"

POLL_INTERVAL = 0.05
AFTER_LAUNCH_TIMEOUT = 8
AFTER_LOGIN_TIMEOUT = 12
AFTER_EXIT_TIMEOUT = 180
FRISTA_LAUNCH_TIMEOUT = 10
MAX_AFTER_ATTEMPTS = 3
FAST_FAIL_AFTER_LOGIN = 8

FRISTA_SUCCESS_TEXTS = (
    "peserta telah terdaftar hari ini",
    "peserta sudah terdaftar",
)

FRISTA_FAIL_TEXTS = (
    "tidak valid",
    "tidak ditemukan",
    "tidak sesuai",
    "belum terdaftar",
    "gagal disimpan",
    "gagal diproses",
    "gagal menyimpan",
    "proses gagal",
    "sidik jari gagal",
    "peserta gagal",
    "registrasi gagal",
    "penolakan",
)

DEFAULT_USER = None
DEFAULT_PASSWORD = None

user32 = ctypes.windll.user32
SW_RESTORE = 9
SW_MINIMIZE = 6

def get_account_from_db():
    """Ambil satu account aktif (tanpa no_peserta)."""
    if mysql is None:
        print("[!] mysql.connector tidak tersedia, memakai default")
        return DEFAULT_USER, DEFAULT_PASSWORD
    connection = None
    cursor = None
    try:
        connection = mysql.connector.connect(**DB_CONFIG, connection_timeout=5)
        cursor = connection.cursor(dictionary=True)
        cursor.execute(
            "SELECT username, password FROM vclaim_accounts "
            "LIMIT 1"
        )
        result = cursor.fetchone()
        if result:
            return result["username"], result["password"]
        print("[!] Akun tidak ditemukan di database, memakai default")
    except Error as exc:
        print(f"[!] Error koneksi database: {exc}, memakai default")
    except Exception as exc:
        print(f"[!] Error ambil akun: {exc}, memakai default")
    finally:
        if cursor is not None:
            try:
                cursor.close()
            except Exception:
                pass
        if connection is not None:
            try:
                if connection.is_connected():
                    connection.close()
            except Exception:
                pass
    return DEFAULT_USER, DEFAULT_PASSWORD


def is_process_running(name):
    target = name.casefold()
    for proc in psutil.process_iter(["name"]):
        try:
            process_name = proc.info["name"]
        except (psutil.NoSuchProcess, psutil.AccessDenied, psutil.ZombieProcess):
            continue
        if process_name and process_name.casefold() == target:
            return True
    return False


def launch_application(executable):
    """Start a GUI app asynchronously from its own installation directory."""
    return subprocess.Popen([executable], cwd=os.path.dirname(executable))


def kill_process(name):
    """Tutup proses secepat mungkin tanpa menunggu (taskkill /F /T detached)."""
    lower = name.lower()
    for proc in psutil.process_iter(["name"]):
        if (proc.info["name"] or "").lower() == lower:
            try:
                proc.kill()
            except Exception:
                pass
    try:
        subprocess.Popen(
            ["taskkill", "/IM", name, "/F", "/T"],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
        )
    except Exception:
        pass


def wait_until(predicate, timeout):
    """Polling cepat: True bila predicate terpenuhi sebelum timeout."""
    deadline = time.monotonic() + timeout
    while True:
        if predicate():
            return True
        if time.monotonic() >= deadline:
            return False
        time.sleep(POLL_INTERVAL)


def find_window(process_name):
    """Cari HWND proses lewat EnumWindows (cepat, tanpa subprocess)."""
    handles = []

    @ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_void_p, ctypes.c_void_p)
    def callback(hwnd, _):
        if not user32.IsWindowVisible(hwnd):
            return True
        pid = ctypes.c_ulong()
        user32.GetWindowThreadProcessId(hwnd, ctypes.byref(pid))
        try:
            proc = psutil.Process(pid.value)
            if proc.name().lower() == process_name.lower():
                handles.append(hwnd)
        except Exception:
            pass
        return len(handles) < 1

    user32.EnumWindows(callback, 0)
    return handles[0] if handles else None


def activate_window(process_name, timeout=5):
    """Aktifkan window proses (restore bila minimize)."""
    deadline = time.monotonic() + timeout
    while True:
        hwnd = find_window(process_name)
        if hwnd:
            user32.ShowWindow(hwnd, SW_RESTORE)
            user32.SetForegroundWindow(hwnd)
            return True
        if time.monotonic() >= deadline:
            return False
        time.sleep(POLL_INTERVAL)


def minimize_window(process_name):
    """Minimize the existing application window without closing its process."""
    hwnd = find_window(process_name)
    if not hwnd:
        return False
    user32.ShowWindow(hwnd, SW_MINIMIZE)
    return True


def clear_frista_number_and_minimize():
    """Clear the participant field and leave Frista running in the background."""
    if not is_process_running(FRISTA_PROCESS_NAME):
        return False
    try:
        if not activate_window(FRISTA_PROCESS_NAME, 2):
            return False
        pyautogui.press("esc")
        time.sleep(0.1)
        pyautogui.click(804, 394)
        pyautogui.hotkey("ctrl", "a")
        pyautogui.press("delete")
        return minimize_window(FRISTA_PROCESS_NAME)
    except Exception as exc:
        print(f"[!] Gagal membersihkan form/minimize Frista: {exc}")
        return False


def fast_type(text, interval=0.02):
    """Tulis cepat ke field aktif."""
    pyautogui.write(text, interval=interval)

def run_after(username, password):
    """Jalankan After.exe, auto login, lalu tunggu proses selesai."""
    print(">>> Menjalankan After.exe ...")
    proc = None

    if not os.path.exists(AFTER_PATH):
        print(f"[!] After.exe tidak ditemukan: {AFTER_PATH}")
        return False

    if not is_process_running(AFTER_PROCESS_NAME):
        proc = launch_application(AFTER_PATH)
    else:
        print(">>> After.exe sudah berjalan, tidak membuka instance baru")

    if not activate_window(AFTER_PROCESS_NAME, AFTER_LAUNCH_TIMEOUT):
        print("[!] Window After.exe tidak muncul")
        if proc is not None:
            kill_process(AFTER_PROCESS_NAME)
        return False

    # Tunggu window benar-benar siap sebelum mengetik
    time.sleep(1.0)

    login_time = time.time()
    pyautogui.write(username, interval=0.05)
    time.sleep(0.2)
    pyautogui.press("tab")
    time.sleep(0.2)
    pyautogui.write(password, interval=0.05)
    time.sleep(0.2)
    pyautogui.press("enter")
    print(">>> Auto login After.exe dikirim")

    fast_deadline = login_time + FAST_FAIL_AFTER_LOGIN
    while time.time() < fast_deadline:
        if not is_process_running(AFTER_PROCESS_NAME):
            print("[!] After.exe tertutup cepat setelah login")
            return False
        time.sleep(POLL_INTERVAL)

    activate_window(AFTER_PROCESS_NAME, 1)

    deadline = time.time() + AFTER_EXIT_TIMEOUT
    while is_process_running(AFTER_PROCESS_NAME) and time.time() < deadline:
        time.sleep(POLL_INTERVAL)

    if is_process_running(AFTER_PROCESS_NAME):
        print("[!] After.exe masih berjalan setelah batas waktu")
        kill_process(AFTER_PROCESS_NAME)
        return False

    if proc is None:
        print("[!] After.exe ditutup/selesai (instance lama), status tidak pasti")
        return False

    code = proc.wait()
    print(f">>> After.exe selesai, exit code: {code}")
    if (time.time() - login_time) < FAST_FAIL_AFTER_LOGIN:
        print("[!] After.exe tertutup terlalu cepat setelah login")
        return False
    return code == 0

def _mask_nomor(nomor):
    s = str(nomor or "")
    if len(s) <= 12:
        return "*" * len(s)
    return s[:4] + ("*" * (len(s) - 12)) + s[-8:]


def get_frista_texts():
    """Baca teks UI window Frista (best-effort, untuk deteksi popup hasil)."""
    ps = r"""
$ErrorActionPreference='Stop'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$targets=@(Get-Process -Name Frista -ErrorAction SilentlyContinue | ForEach-Object { $_.Id })
if($targets.Count -eq 0){ exit 1 }
$cond=[System.Windows.Automation.Condition]::TrueCondition
$out=@()
foreach($p in (Get-Process -Name Frista -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 })){
  try{
    $root=[System.Windows.Automation.AutomationElement]::FromHandle($p.MainWindowHandle)
    foreach($e in $root.FindAll([System.Windows.Automation.TreeScope]::Descendants,$cond)){
      $n=$e.Current.Name
      if($n -and $n.Length -gt 1){ $out += $n }
    }
  }catch{}
}
($out | Select-Object -Unique) -join ' ~ '
"""
    try:
        r = subprocess.run(
            ["powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass", "-Command", ps],
            capture_output=True, text=True, timeout=1,
            creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
        )
        return (r.stdout or "").lower()
    except Exception:
        return ""


def is_frista_login_form_visible():
    """Return whether a visible Frista password field indicates login is needed."""
    ps = r"""
$ErrorActionPreference='Stop'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$processes=@(Get-Process -Name Frista -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 })
if($processes.Count -eq 0){ Write-Output 'APP_CLOSED'; exit 2 }
$hasWindowTitle=$false
foreach($p in $processes){
  $title=($p.MainWindowTitle -as [string]).Trim()
  if($title){
    $hasWindowTitle=$true
    if($title -match '(?i)login'){
      Write-Output 'LOGIN_REQUIRED'
      exit 0
    }
  }
  try{
    $root=[System.Windows.Automation.AutomationElement]::FromHandle($p.MainWindowHandle)
    $all=$root.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)
    foreach($e in $all){
      try{
        $c=$e.Current
        if($c.ControlType -eq [System.Windows.Automation.ControlType]::Edit -and
          $c.IsPassword -and $c.IsEnabled -and -not $c.IsOffscreen){
          Write-Output 'LOGIN_REQUIRED'
          exit 0
        }
      }catch{}
    }
  }catch{}
}
if($hasWindowTitle){ Write-Output 'SESSION_ACTIVE'; exit 0 }
Write-Output 'CHECK_FAILED'
exit 3
"""
    result = subprocess.run(
        ["powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass", "-Command", ps],
        capture_output=True,
        text=True,
        timeout=3,
        creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
    )
    output = (result.stdout or "").strip()
    if result.returncode != 0 or "CHECK_FAILED" in output or "APP_CLOSED" in output:
        raise RuntimeError(
            f"Gagal memeriksa status login Frista (exit {result.returncode}): "
            f"{(result.stderr or output).strip()}"
        )
    return "LOGIN_REQUIRED" in output


def get_frista_texts_ocr():
    """Fallback OCR (belum tersedia): kembalikan teks kosong."""
    return ""


def _rapikan_teks(teks):
    """Lowercase, ubah pemisah '~' jadi spasi, rapatkan spasi."""
    try:
        return " ".join(str(teks or "").lower().replace("~", " ").split())
    except Exception:
        return ""


def _is_frista_terdaftar(texts):
    """True hanya bila ada 'Peserta telah terdaftar hari ini'/'Peserta sudah terdaftar'."""
    t = _rapikan_teks(texts)
    return any(k in t for k in FRISTA_SUCCESS_TEXTS)


def _is_frista_gagal(texts):
    """True bila ada teks hasil gagal (selain teks sukses)."""
    t = _rapikan_teks(texts)
    if _is_frista_terdaftar(t):
        return False
    return any(k in t for k in FRISTA_FAIL_TEXTS)


# ===== FRISTA =====
def start_frista_and_login(username, password, nomor=None, result_file=None):
    """Use Frista, log in only when needed, then fill and monitor the participant number."""
    nomor_dikirim = False
    if not os.path.exists(FRISTA_PATH):
        print(f"[!] Frista.exe tidak ditemukan: {FRISTA_PATH}")
        return False

    app_was_running = is_process_running(FRISTA_PROCESS_NAME)
    if not app_was_running:
        print(">>> Membuka Frista ...")
        launch_application(FRISTA_PATH)
    else:
        print(">>> Frista sudah berjalan, lanjut pengisian otomatis")

    shown = False
    deadline = time.time() + FRISTA_LAUNCH_TIMEOUT
    while time.time() < deadline:
        hwnd = find_window(FRISTA_PROCESS_NAME)
        if hwnd:
            user32.ShowWindow(hwnd, SW_RESTORE)
            user32.BringWindowToTop(hwnd)
            user32.SetForegroundWindow(hwnd)
            shown = True
            break
        if not is_process_running(FRISTA_PROCESS_NAME):
            time.sleep(POLL_INTERVAL)
            continue
        time.sleep(POLL_INTERVAL)

    if not shown and not wait_until(
        lambda: is_process_running(FRISTA_PROCESS_NAME), 2
    ):
        print("[!] Frista gagal start")
        return False

    try:
        time.sleep(0.1)
        if not activate_window(FRISTA_PROCESS_NAME, 2):
            hwnd = find_window(FRISTA_PROCESS_NAME)
            if hwnd:
                user32.ShowWindow(hwnd, SW_RESTORE)
                user32.BringWindowToTop(hwnd)
                user32.SetForegroundWindow(hwnd)
        hwnd = find_window(FRISTA_PROCESS_NAME)
        if hwnd:
            user32.BringWindowToTop(hwnd)
            user32.SetForegroundWindow(hwnd)

        old_pause = pyautogui.PAUSE
        pyautogui.PAUSE = 0
        try:
            perlu_login = not app_was_running
            if app_was_running:
                perlu_login = is_frista_login_form_visible()

             if perlu_login:
                pyautogui.click(587,507)
                pyautogui.hotkey("ctrl", "a")
                pyautogui.write(username, interval=0)

                pyautogui.click(587,574)
                pyautogui.hotkey("ctrl", "a")
                pyautogui.write(password, interval=0)

                pyautogui.click(643,659)
                print(">>> Auto login Frista dikirim (form login terdeteksi)")
                time.sleep(1.0)
            else:
                print(">>> Sesi Frista masih aktif, login dilewati")

            if nomor:
                activate_window(FRISTA_PROCESS_NAME, 3)
                hwnd = find_window(FRISTA_PROCESS_NAME)
                if hwnd:
                    user32.BringWindowToTop(hwnd)
                    user32.SetForegroundWindow(hwnd)
                time.sleep(0.1)
                pyautogui.click(804,394)
                pyautogui.hotkey("ctrl", "a")
                pyautogui.write(str(nomor), interval=0)
                pyautogui.press("enter")
                nomor_dikirim = True
                print(f">>> No peserta dikirim: {_mask_nomor(nomor)}")

                wait_total = 10
                batal_coords = [
                    (959,626), (1060,641), (1060,608), (862,612),
                    (959,594), (901,633), (958,649), (833,638), (1042,616),
                ]
                # Countdown tampil di layar Windows via PowerShell (tanpa tkinter Python).
                ps_countdown = (
                    "Add-Type -AssemblyName System.Windows.Forms; "
                    "$f=New-Object System.Windows.Forms.Form; "
                    "$f.FormBorderStyle='None'; $f.TopMost=$true; $f.BackColor=[System.Drawing.Color]::Black; "
                    "$f.Opacity=0.7; $f.Width=300; $f.Height=120; "
                    "$f.StartPosition='CenterScreen'; "
                    "$l=New-Object System.Windows.Forms.Label; $l.ForeColor=[System.Drawing.Color]::White; "
                    "$l.Font=New-Object System.Drawing.Font('Arial',48,[System.Drawing.FontStyle]::Bold); "
                    "$l.TextAlign='MiddleCenter'; $l.Dock='Fill'; $f.Controls.Add($l); "
                    "for($i=10;$i -ge 1;$i--){ $l.Text=$i.ToString(); $f.Refresh(); Start-Sleep -Seconds 1 } "
                    "$f.Close()"
                )
                try:
                    subprocess.Popen(
                        ["powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass", "-Command", ps_countdown],
                        creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
                    )
                except Exception:
                    pass
                for sisa in range(wait_total, 0, -1):
                    print(f">>> Countdown: {sisa}", flush=True)
                    time.sleep(1)

                activate_window(FRISTA_PROCESS_NAME, 2)
                hwnd = find_window(FRISTA_PROCESS_NAME)
                if hwnd:
                    user32.BringWindowToTop(hwnd)
                    user32.SetForegroundWindow(hwnd)
                pyautogui.click(944,524)
                print(">>> Ambil foto dikirim (koordinat 944,524)")

                print(">>> Monitoring: nomor tetap terisi, deteksi hasil Frista...")
                monitor_deadline = time.time() + 130  # detik
                last_refill = time.time()
                last_text_check = 0
                success = False
                failed = False

                def _refill_now(reason=""):
                    activate_window(FRISTA_PROCESS_NAME, 2)
                    hwnd = find_window(FRISTA_PROCESS_NAME)
                    if hwnd:
                        user32.ShowWindow(hwnd, SW_RESTORE)
                        user32.BringWindowToTop(hwnd)
                        user32.SetForegroundWindow(hwnd)
                    time.sleep(0.1)
                    pyautogui.click(804, 393)
                    time.sleep(0.05)
                    pyautogui.hotkey("ctrl", "a")
                    pyautogui.press("delete")
                    pyautogui.write(str(nomor), interval=0)
                    pyautogui.press("enter")
                    if reason:
                        print(f">>> {reason}, no peserta diisi ulang: {_mask_nomor(nomor)}")

                while time.time() < monitor_deadline:
                    if not is_process_running(FRISTA_PROCESS_NAME):
                        print(">>> Frista tertutup tanpa teks sukses")
                        break

                    now = time.time()

                    if now - last_text_check >= 0.5:
                        last_text_check = now
                        try:
                            texts = get_frista_texts()
                            if not _is_frista_terdaftar(texts):
                                texts = texts + " " + get_frista_texts_ocr()
                            if _is_frista_gagal(texts):
                                print(">>> Hasil Frista gagal (teks validasi tidak cocok)")
                                failed = True
                                break
                            if _is_frista_terdaftar(texts):
                                print(">>> Hasil Frista: Peserta telah terdaftar hari ini / sudah terdaftar (berhasil)")
                                success = True
                                break
                        except Exception:
                            pass

                    if not success and now - last_refill >= 15.0:
                        try:
                            texts = get_frista_texts()
                            if _is_frista_gagal(texts):
                                print(">>> Hasil Frista gagal (teks validasi tidak cocok)")
                                failed = True
                                break
                            if _is_frista_terdaftar(texts):
                                print(">>> Hasil Frista: Peserta telah terdaftar hari ini / sudah terdaftar (berhasil)")
                                success = True
                                break
                        except Exception:
                            pass
                        if not success:
                            _refill_now()
                            last_refill = time.time()

                    down = bool(user32.GetAsyncKeyState(0x01) & 0x8000)
                    if down:
                        pt = wintypes.POINT()
                        if user32.GetCursorPos(ctypes.byref(pt)):
                            for bx, by in batal_coords:
                                if abs(pt.x - bx) <= 60 and abs(pt.y - by) <= 60:
                                    time.sleep(0.2)
                                    _refill_now("Batal terdeteksi")
                                    last_refill = time.time()
                                    break
                    time.sleep(0.05)

                if success:
                    print(">>> FRISTA_SUCCESS")
                elif failed:
                    print(">>> FRISTA_FAILED")
                else:
                    print(">>> FRISTA_FAILED (teks sukses tidak ditemukan)")

                form_cleared = clear_frista_number_and_minimize()
                if form_cleared:
                    print(">>> Nomor Frista dibersihkan, aplikasi diminimalkan")
                else:
                    print("[!] Form Frista tidak berhasil dibersihkan/minimalkan")
                if result_file:
                    try:
                        with open(result_file, "w", encoding="utf-8") as rf:
                            rf.write("SUCCESS" if success else "FAILED")
                    except Exception as exc:
                        print(f"[!] Gagal menulis status Frista: {exc}")
        finally:
            pyautogui.PAUSE = old_pause
            if not nomor and is_process_running(FRISTA_PROCESS_NAME):
                if minimize_window(FRISTA_PROCESS_NAME):
                    print(">>> Frista diminimalkan")
                else:
                    print("[!] Window Frista tidak ditemukan untuk diminimalkan")
    except Exception as exc:
        print(f"[!] Gagal auto-login/isi Frista: {exc}")
        if is_process_running(FRISTA_PROCESS_NAME):
            if nomor_dikirim:
                clear_frista_number_and_minimize()
            else:
                minimize_window(FRISTA_PROCESS_NAME)
        if result_file:
            try:
                with open(result_file, "w", encoding="utf-8") as rf:
                    rf.write("FAILED")
            except Exception as file_exc:
                print(f"[!] Gagal menulis status Frista: {file_exc}")
        return False

    return True


# ===== EKSEKUSI =====
def main():
    username, password = get_account_from_db()
    print(f"User: {username}, Password: {'*' * len(password)}")

    # Sidik jari dinonaktifkan sementara — hanya Frista yang digunakan.
    # Kode sidik jari tetap disimpan (tidak dihapus) di bawah ini.
    # for attempt in range(1, MAX_AFTER_ATTEMPTS + 1):
    #     print(f">>> Percobaan sidik jari {attempt}/{MAX_AFTER_ATTEMPTS}")
    #     if run_after(username, password):
    #         print("[OK] Sidik jari berhasil diproses")
    #         return 0
    #
    #     print(f"[!] Sidik jari gagal pada percobaan {attempt}")
    #     if is_process_running(AFTER_PROCESS_NAME):
    #         kill_process(AFTER_PROCESS_NAME)
    #     if attempt < MAX_AFTER_ATTEMPTS:
    #         time.sleep(0.3)
    #
    # print("Sidik jari gagal, membuka Frista")
    if start_frista_and_login(username, password):
        return 2

    print("Gagal membuka Frista")
    return 1


if __name__ == "__main__":
    args = sys.argv[1:]
    cli_user = None
    cli_pass = None
    cli_nomor = None
    cli_result = None
    i = 0
    while i < len(args):
        if args[i] in ("--username", "-u") and i + 1 < len(args):
            cli_user = args[i + 1]
            i += 2
        elif args[i] in ("--password", "-p") and i + 1 < len(args):
            cli_pass = args[i + 1]
            i += 2
        elif args[i] in ("--nomor", "-n", "--no-peserta") and i + 1 < len(args):
            cli_nomor = args[i + 1]
            i += 2
        elif args[i] in ("--result-file", "-r") and i + 1 < len(args):
            cli_result = args[i + 1]
            i += 2
        else:
            i += 1

    # Sidik jari dinonaktifkan sementara — hanya gunakan Frista.
    # Kode sidik jari tetap disimpan (tidak dihapus) di bawah ini.
    if any(a in ("--frista", "--frista-only", "frista") for a in args):
        if cli_user and cli_pass:
            username, password = cli_user, cli_pass
        else:
            try:
                username, password = get_account_from_db()
            except Exception as exc:
                print(f"[!] Gagal ambil akun: {exc}")
                sys.exit(1)
        print(f"User: {username}, Password: {'*' * len(password)}")
        ok = start_frista_and_login(username, password, nomor=cli_nomor, result_file=cli_result)
        sys.exit(2 if ok else 1)

    if any(a in ("--frista", "--frista-only", "frista") for a in args):
        # print("[!] Frista dinonaktifkan, hanya sidik jari yang digunakan")
        # sys.exit(1)
        
        if cli_user and cli_pass:
            username, password = cli_user, cli_pass
        else:
            try:
                username, password = get_account_from_db()
            except Exception as exc:
                print(f"[!] Gagal ambil akun: {exc}")
                sys.exit(1)
        print(f"User: {username}, Password: {'*' * len(password)}")
        ok = start_frista_and_login(username, password, nomor=cli_nomor, result_file=cli_result)
        sys.exit(2 if ok else 1)

    try:
        sys.exit(main())
    except Exception as exc:
        print(f"[!] Gagal: {exc}")
        sys.exit(1)
