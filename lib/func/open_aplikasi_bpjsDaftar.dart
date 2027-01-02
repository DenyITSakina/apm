import 'dart:async';
import 'dart:io';

import 'package:apm/dialog/top_toast.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:apm/api/vclaim_api_service.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';

const int vkReturn = 0x0D;
const int vkTab = 0x09;

const String sidikJariExePath =
    r"C:\Program Files (x86)\BPJS Kesehatan\Aplikasi Sidik Jari BPJS Kesehatan\After.exe";
const String fristaExePath = r"C:\frista\Frista.exe";

const Duration _sidikJariLaunchTimeout = Duration(seconds: 1);
const Duration _sidikJariExitTimeout = Duration(seconds: 10);
const Duration _sidikJariStatusPollInterval = Duration(milliseconds: 500);
const int _sidikJariOcrPollInterval = 4;
const int _maxSidikJariAttempts = 1;

const int _maxLogBytes = 2 * 1024 * 1024;

File? _logFile;

File _resolusiLogFile() {
  final cached = _logFile;
  if (cached != null) {
    return cached;
  }

  final kandidat = <File>[
    File(
      '${Directory.current.path}${Platform.pathSeparator}sidik_jari_log.txt',
    ),
    File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}sidik_jari_log.txt',
    ),
  ];

  for (final file in kandidat) {
    try {
      file.writeAsStringSync('', mode: FileMode.append);
      _logFile = file;
      return file;
    } catch (_) {
      // coba lokasi berikutnya
    }
  }

  _logFile = kandidat.last;
  return _logFile!;
}

void _logSidikJari(String pesan) {
  final stamp = DateTime.now().toIso8601String();
  final baris = "[$stamp] $pesan";
  debugPrint("[SidikJari] $pesan");

  try {
    final file = _resolusiLogFile();
    if (file.existsSync() && file.lengthSync() > _maxLogBytes) {
      file.writeAsStringSync('');
    }
    file.writeAsStringSync('$baris\n', mode: FileMode.append, flush: true);
  } catch (e) {
    debugPrint("Gagal menulis log sidik jari: $e");
  }
}

Future<bool> isSidikJariRunning() async {
  if (kIsWeb) {
    debugPrint('Fitur proses native tidak tersedia di web');
    return false;
  }

  try {
    final result = await Process.run('tasklist', [
      '/FI',
      'IMAGENAME eq After.exe',
      '/NH',
    ], runInShell: false);
    final output = result.stdout.toString();
    if (!output.contains("After.exe")) {
      _logSidikJari("After.exe tidak berjalan");
    }
    return output.contains("After.exe");
  } catch (e) {
    debugPrint("Gagal cek proses After.exe: $e");
    return false;
  }
}

Future<bool> waitUntil(
  Future<bool> Function() condition, {
  required Duration timeout,
  Duration interval = Duration.zero,
}) async {
  final stopwatch = Stopwatch()..start();
  while (true) {
    try {
      if (await condition()) {
        return true;
      }
    } catch (e) {
      debugPrint("waitUntil error: $e");
    }
    if (stopwatch.elapsed >= timeout) {
      return false;
    }
    if (interval > Duration.zero) {
      await Future<void>.delayed(interval);
    }
  }
}

Future<void> closeSidikJariExe() async {
  if (kIsWeb) {
    return;
  }

  try {
    await Process.run('taskkill', [
      '/IM',
      'After.exe',
      '/F',
      '/T',
    ], runInShell: false);
  } catch (_) {}
}

void tutupSidikJariCepat() {
  unawaited(closeSidikJariExe());
}

Future<void> _bersihkanDanMinimalkanSidikJari() async {
  if (kIsWeb) return;

  const script = r'''
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class SidikJariWindow {
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
}
"@

$processes = @(Get-Process -Name After -ErrorAction SilentlyContinue |
  Where-Object { $_.MainWindowHandle -ne 0 })
if ($processes.Count -eq 0) { Write-Output 'APP_CLOSED'; exit 0 }

$proc = $null
$root = $null
foreach ($candidate in $processes) {
  try {
    $candidateRoot = [System.Windows.Automation.AutomationElement]::FromHandle($candidate.MainWindowHandle)
    $condition = New-Object System.Windows.Automation.PropertyCondition(
      [System.Windows.Automation.AutomationElement]::AutomationIdProperty, 'ao')
    if ($candidateRoot.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $condition)) {
      $proc = $candidate
      $root = $candidateRoot
      break
    }
  } catch { }
}

if (-not $proc) { $proc = $processes[0]; $root = [System.Windows.Automation.AutomationElement]::FromHandle($proc.MainWindowHandle) }
[SidikJariWindow]::ShowWindow($proc.MainWindowHandle, 9) | Out-Null
[SidikJariWindow]::SetForegroundWindow($proc.MainWindowHandle) | Out-Null

$popupCocok = $false
$afterPids = @($processes | ForEach-Object { $_.Id })
try {
  $topWindows = [System.Windows.Automation.AutomationElement]::RootElement.FindAll(
    [System.Windows.Automation.TreeScope]::Children,
    [System.Windows.Automation.Condition]::TrueCondition)
  foreach ($window in $topWindows) {
    try {
      if ($afterPids -notcontains $window.Current.ProcessId) { continue }
      $elements = $window.FindAll(
        [System.Windows.Automation.TreeScope]::Descendants,
        [System.Windows.Automation.Condition]::TrueCondition)
      $texts = @($window.Current.Name)
      foreach ($element in $elements) {
        if ($element.Current.Name) { $texts += $element.Current.Name }
      }
      $dialogText = $texts -join ' '
      if ($dialogText -match '(?i)sidik\s+jari(?:\s+peserta)?\s+tidak\s+ditemukan') {
        $popupCocok = $true
        $okButton = $null
        foreach ($element in $elements) {
          try {
            $current = $element.Current
            if ($current.ControlType -eq [System.Windows.Automation.ControlType]::Button -and
              $current.Name.Trim() -match '^(?i:ok|oke)$') {
              $okButton = $element
              break
            }
          } catch { }
        }
        if ($okButton) {
          try {
            $okButton.GetCurrentPattern(
              [System.Windows.Automation.InvokePattern]::Pattern).Invoke()
            Write-Output 'FINGERPRINT_NOT_FOUND_OK_CLICKED'
          } catch {
            Write-Output ('FINGERPRINT_NOT_FOUND_OK_FAILED ' + $_.Exception.Message)
          }
        } else {
          Write-Output 'FINGERPRINT_NOT_FOUND_OK_BUTTON_NOT_FOUND'
        }
        break
      }
    } catch { }
  }
} catch {
  Write-Output ('POPUP_DETECTION_FAILED ' + $_.Exception.Message)
}

if (-not $popupCocok) {
  [System.Windows.Forms.SendKeys]::SendWait('{ESC}')
}
Start-Sleep -Milliseconds 150
$root = [System.Windows.Automation.AutomationElement]::FromHandle($proc.MainWindowHandle)

$condition = New-Object System.Windows.Automation.PropertyCondition(
  [System.Windows.Automation.AutomationElement]::AutomationIdProperty, 'au')
$number = $root.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $condition)
if ($number) {
  try {
    $number.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).SetValue('')
    Write-Output 'NUMBER_CLEARED'
  } catch {
    try {
      $number.SetFocus()
      [System.Windows.Forms.SendKeys]::SendWait('^a')
      [System.Windows.Forms.SendKeys]::SendWait('{DELETE}')
      Write-Output 'NUMBER_CLEARED'
    } catch {
      Write-Output ('NUMBER_CLEAR_FAILED ' + $_.Exception.Message)
    }
  }
} else {
  Write-Output 'NUMBER_FIELD_NOT_FOUND'
}
[SidikJariWindow]::ShowWindow($proc.MainWindowHandle, 6) | Out-Null
''';

  try {
    final result = await Process.run('powershell.exe', [
      '-NoProfile',
      '-ExecutionPolicy',
      'Bypass',
      '-Command',
      script,
    ]);
    final output = result.stdout.toString().trim();
    if (result.exitCode != 0) {
      _logSidikJari(
        "Gagal membersihkan/minimalkan After.exe: ${result.stderr}",
      );
    } else if (output.contains('APP_CLOSED')) {
      _logSidikJari("After.exe sudah tertutup; cleanup tidak diperlukan");
    } else {
      if (output.contains('FINGERPRINT_NOT_FOUND_OK_CLICKED')) {
        _logSidikJari(
          "Popup sidik jari tidak ditemukan dikonfirmasi dengan tombol OK",
        );
      }
      if (output.contains('FINGERPRINT_NOT_FOUND_OK_BUTTON_NOT_FOUND') ||
          output.contains('FINGERPRINT_NOT_FOUND_OK_FAILED') ||
          output.contains('POPUP_DETECTION_FAILED')) {
        _logSidikJari("Gagal klik OK popup sidik jari: $output");
      }
      if (output.contains('NUMBER_CLEAR_FAILED') ||
          output.contains('NUMBER_FIELD_NOT_FOUND')) {
        _logSidikJari("Peringatan cleanup After.exe: $output");
      } else if (!output.contains('FINGERPRINT_NOT_FOUND_OK_CLICKED') &&
          !output.contains('FINGERPRINT_NOT_FOUND_OK_BUTTON_NOT_FOUND') &&
          !output.contains('FINGERPRINT_NOT_FOUND_OK_FAILED') &&
          !output.contains('POPUP_DETECTION_FAILED')) {
        _logSidikJari("After.exe tetap berjalan; cleanup: $output");
      }
    }
  } catch (e) {
    _logSidikJari("Gagal membersihkan/minimalkan After.exe: $e");
  }
}

String _escapePowerShell(String value) => value.replaceAll("'", "''");

Future<List<String>> getSidikJariWindowTitles() async {
  if (kIsWeb) {
    return const [];
  }

  final script = r'''
$sig = @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WndEnum {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
}
"@
Add-Type -TypeDefinition $sig
$targets = @(Get-Process -Name After -ErrorAction SilentlyContinue | ForEach-Object { $_.Id })
if ($targets.Count -eq 0) { Write-Output ""; exit 0 }
$found = New-Object System.Collections.ArrayList
$cb = [WndEnum+EnumProc]{
  param($h, $l)
  $procId = 0
  [WndEnum]::GetWindowThreadProcessId($h, [ref]$procId) | Out-Null
  if ($targets -contains $procId) {
    $sb = New-Object System.Text.StringBuilder 512
    [WndEnum]::GetWindowText($h, $sb, 512) | Out-Null
    if ($sb.Length -gt 0) { $found.Add($sb.ToString()) | Out-Null }
  }
  return $true
}
[WndEnum]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
Write-Output ($found -join '~')
''';

  try {
    final result = await Process.run('powershell.exe', [
      '-NoProfile',
      '-ExecutionPolicy',
      'Bypass',
      '-Command',
      script,
    ]);

    final output = result.stdout.toString().trim();
    if (output.isEmpty) {
      return const [];
    }
    return output
        .split('~')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  } catch (e) {
    debugPrint("Gagal membaca judul window: $e");
    return const [];
  }
}

enum SidikJariStatus { selesai, popupError, timeout }

const String _namaScriptOtomatis = 'sidik_jari_otomatis.ps1';
const String _namaScriptStatus = 'sidik_jari_status.ps1';
const String _namaScriptOcr = 'sidik_jari_ocr.ps1';

const List<String> _teksSuksesSidikJari = [
  'Sidik Jari Peserta Sudah Terdaftar',
  'Peserta Sudah Terdaftar',
  'Peserta Telah Terdaftar',
];

final Set<String> _teksSuksesSidikJariLower = _teksSuksesSidikJari
    .map((k) => k.toLowerCase())
    .toSet();

const String _isiScriptOcr = r'''
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Runtime.WindowsRuntime
Add-Type -AssemblyName System.Drawing
$ocrEngineType = [Type]'Windows.Media.Ocr.OcrEngine, Windows.Foundation, ContentType=WindowsRuntime'
$ocrResultType = [Type]'Windows.Media.Ocr.OcrResult, Windows.Foundation, ContentType=WindowsRuntime'
$bitmapDecoderType = [Type]'Windows.Graphics.Imaging.BitmapDecoder, Windows.Graphics.Imaging, ContentType=WindowsRuntime'
$softwareBitmapType = [Type]'Windows.Graphics.Imaging.SoftwareBitmap, Windows.Graphics.Imaging, ContentType=WindowsRuntime'
$randomAccessStreamType = [Type]'Windows.Storage.Streams.RandomAccessStream, Windows.Storage.Streams, ContentType=WindowsRuntime'
$asTask = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]

$ocrEngine = $ocrEngineType::TryCreateFromUserProfileLanguages()
if (-not $ocrEngine) { Write-Output 'OCR_ERROR=OCR engine tidak tersedia'; exit 0 }

$targets = @(Get-Process -Name After -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | ForEach-Object { $_.Id })
if ($targets.Count -eq 0) { Write-Output 'OCR_ERROR=After.exe tidak memiliki window'; exit 0 }

Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class WndList {
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  public struct RECT { public int Left, Top, Right, Bottom; }
}
"@

$handles = New-Object System.Collections.ArrayList
$cb = [WndList+EnumProc]{
  param($h, $l)
  if ([WndList]::IsWindowVisible($h)) {
    $procId = 0
    [WndList]::GetWindowThreadProcessId($h, [ref]$procId) | Out-Null
    if ($targets -contains $procId) { $handles.Add($h) | Out-Null }
  }
  return $true
}
[WndList]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null

$allText = @()
$captureErrors = @()
foreach ($h in $handles) {
  $bmp = $null
  $g = $null
  $stream = $null
  $ras = $null
  try {
    $rect = New-Object WndList+RECT
    if (-not [WndList]::GetWindowRect($h, [ref]$rect)) { continue }
    $w = $rect.Right - $rect.Left
    $hgt = $rect.Bottom - $rect.Top
    if ($w -le 0 -or $hgt -le 0) { continue }

    $bmp = New-Object System.Drawing.Bitmap $w, $hgt
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($rect.Left, $rect.Top, 0, 0, $bmp.Size,
      [System.Drawing.CopyPixelOperation]::SourceCopy)

    $stream = New-Object System.IO.MemoryStream
    $bmp.Save($stream, [System.Drawing.Imaging.ImageFormat]::Png)
    $stream.Position = 0

    $ras = $randomAccessStreamType::FromStream($stream)
    $bitmap = $bitmapDecoderType::CreateAsync($ras)
    $task = $asTask.MakeGenericMethod($bitmapDecoderType).Invoke($null, @($bitmap))
    $decoder = $task.Result
    $swb = $decoder.GetSoftwareBitmapAsync()
    $task2 = $asTask.MakeGenericMethod($softwareBitmapType).Invoke($null, @($swb))
    $softwareBitmap = $task2.Result

    $result = $ocrEngine.RecognizeAsync($softwareBitmap)
    $task3 = $asTask.MakeGenericMethod($ocrResultType).Invoke($null, @($result))
    $ocrResult = $task3.Result

    foreach ($line in $ocrResult.Lines) {
      $txt = $line.Text.Trim()
      if ($txt.Length -gt 1) { $allText += $txt }
    }
    $ras.Dispose()
    $ras = $null
  } catch {
    $captureErrors += $_.Exception.Message
  } finally {
    if ($ras) { $ras.Dispose() }
    if ($stream) { $stream.Dispose() }
    if ($g) { $g.Dispose() }
    if ($bmp) { $bmp.Dispose() }
  }
}
$unique = @($allText | Select-Object -Unique)
if ($unique.Count -gt 0) {
  Write-Output ('OCR_TEXT=' + ($unique -join ' ~ '))
} elseif ($captureErrors.Count -gt 0) {
  Write-Output ('OCR_ERROR=' + (($captureErrors | Select-Object -Unique) -join ' | '))
} else {
  Write-Output 'OCR_EMPTY'
}
exit 0
''';

const List<String> _kunciGagal = [
  'data gagal disimpan',
  'gagal disimpan',
  'tidak ditemukan',
  'tidak bisa dikenali',
  'sidik jari tidak di kenali',
  'tidak di kenali',
  'sidik jari tidak valid',
  'belum terdaftar',
  'tidak sesuai',
  'harus 13 digit',
  'harus 16 digit',
  'format no',
  'penolakan',
  'tidak dapat terhubung',
  'tidak dapat tehubung',
  'transaksi belum dapat diproses',
  'internal_server_error',
  'sudah kadaluarsa',
  'update versi terbaru',
  'koneksi mesin harus diisi',
  'url mesin harus diisi',
  'ip address salah',
  'ip lan harus diisi',
  'harus diisi',
  'pastikan mesin fingerprint terhubung dengan pc',
  'mesin fingerprint terhubung',
];

final Set<String> _kunciGagalLower = _kunciGagal
    .map((k) => k.toLowerCase())
    .toSet();

String _rapikanTeks(String teks) {
  return teks
      .toLowerCase()
      .replaceAll('~', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

bool _mengandungKunciGagal(String teks) {
  final t = _rapikanTeks(teks);
  for (final k in _kunciGagalLower) {
    if (t.contains(k)) return true;
  }
  return false;
}

const List<String> _kunciPeringatan = ['mesin fingerprint terhubung'];

const List<String> _kunciDialogInfo = [
  'changelog',
  'penambahan kategori',
  'perbaikan bug',
  'versi 2.',
  'update tersedia',
  "what's new",
  'info versi',
];

bool _adalahDialogInfo(String teks) {
  final t = _rapikanTeks(teks);
  return _kunciDialogInfo.any(t.contains) &&
      !_mengandungKunciGagal(t) &&
      !_mengandungTeksSukses(t);
}

bool _mengandungTeksSukses(String teks) {
  final t = _rapikanTeks(teks);
  return _teksSuksesSidikJariLower.any(t.contains);
}

SidikJariStatus? _klasifikasiDialog(String teks) {
  final t = _rapikanTeks(teks);
  if (_mengandungTeksSukses(t)) {
    return SidikJariStatus.selesai;
  }
  if (_kunciPeringatan.any(t.contains)) {
    return null;
  }
  return SidikJariStatus.popupError;
}

SidikJariStatus? _klasifikasiWindowUtama(String teks) {
  final t = _rapikanTeks(teks);
  if (_mengandungKunciGagal(t)) {
    return SidikJariStatus.popupError;
  }
  return null;
}

String? lastTeksSidikJari;

String _ringkasTeks(String teks) {
  final bagian = teks.split('~').map((e) => e.trim());
  final mencurigakan = bagian.where((e) {
    final t = _rapikanTeks(e);
    return _mengandungKunciGagal(t) ||
        _mengandungTeksSukses(t) ||
        _kunciPeringatan.any(t.contains);
  }).toList();
  if (mencurigakan.isEmpty) {
    final semua = teks
        .split('~')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty);
    final gabung = semua.join(' | ');
    return gabung.isEmpty ? 'teks UI tidak terbaca' : gabung;
  }
  return mencurigakan.join(' | ');
}

Future<SidikJariStatus> waitSidikJariSelesai(Duration timeout) async {
  lastTeksSidikJari = null;
  final stopwatch = Stopwatch()..start();
  var sudahBacaTeks = false;
  var sudahAbaikanDialogInfo = false;
  var nomorPolling = 0;

  bool validasiSukses(String teks) => _mengandungTeksSukses(teks);

  while (true) {
    final statusUi = await bacaStatusSidikJari(
      cobaOcr: nomorPolling % _sidikJariOcrPollInterval == 0,
    );
    nomorPolling++;

    if (!statusUi.aplikasiTerbuka) {
      _logSidikJari(
        sudahBacaTeks
            ? "Aplikasi menutup diri tanpa teks sukses"
            : "Aplikasi menutup diri (${stopwatch.elapsed.inSeconds} dtk setelah nomor dikirim)",
      );
      lastTeksSidikJari = 'aplikasi menutup diri tanpa teks sukses';
      return SidikJariStatus.popupError;
    }

    sudahBacaTeks = true;

    final dialogInfo = _adalahDialogInfo(statusUi.dialog);
    if (dialogInfo && !sudahAbaikanDialogInfo) {
      sudahAbaikanDialogInfo = true;
      _logSidikJari(
        "Dialog informasional diabaikan: ${_ringkasTeks(statusUi.dialog)}",
      );
    }

    final teksGabungan =
        '${dialogInfo ? '' : statusUi.dialog} ${statusUi.windowUtama} ${statusUi.peringatan}';

    if (!dialogInfo && validasiSukses(statusUi.dialog)) {
      lastTeksSidikJari = _ringkasTeks(statusUi.dialog);
      _logSidikJari("Sukses terdeteksi (dialog): $lastTeksSidikJari");
      await _bersihkanDanMinimalkanSidikJari();
      return SidikJariStatus.selesai;
    }
    if (validasiSukses(statusUi.windowUtama)) {
      lastTeksSidikJari = _ringkasTeks(statusUi.windowUtama);
      _logSidikJari("Sukses terdeteksi (window utama): $lastTeksSidikJari");
      await _bersihkanDanMinimalkanSidikJari();
      return SidikJariStatus.selesai;
    }
    if (validasiSukses(teksGabungan)) {
      lastTeksSidikJari = _ringkasTeks(teksGabungan);
      _logSidikJari("Sukses terdeteksi (gabungan): $lastTeksSidikJari");
      await _bersihkanDanMinimalkanSidikJari();
      return SidikJariStatus.selesai;
    }

    if (_mengandungKunciGagal(teksGabungan)) {
      lastTeksSidikJari = _ringkasTeks(teksGabungan);
      _logSidikJari("Teks gagal terdeteksi: $lastTeksSidikJari");
      await _bersihkanDanMinimalkanSidikJari();
      return SidikJariStatus.popupError;
    }

    if (!dialogInfo && statusUi.dialog.isNotEmpty) {
      lastTeksSidikJari = _ringkasTeks(statusUi.dialog);
      final statusDialog = _klasifikasiDialog(statusUi.dialog);
      if (statusDialog != null) {
        if (statusDialog == SidikJariStatus.popupError) {
          await _bersihkanDanMinimalkanSidikJari();
        } else if (statusDialog == SidikJariStatus.selesai) {
          await _bersihkanDanMinimalkanSidikJari();
        }
        _logSidikJari("Dialog hasil terdeteksi: $lastTeksSidikJari");
        return statusDialog;
      }
    }

    final statusUtama = _klasifikasiWindowUtama(statusUi.windowUtama);
    if (statusUtama == SidikJariStatus.popupError) {
      lastTeksSidikJari = _ringkasTeks(statusUi.windowUtama);
      _logSidikJari("Teks penolakan terdeteksi: $lastTeksSidikJari");
      await _bersihkanDanMinimalkanSidikJari();
      return SidikJariStatus.popupError;
    }

    if (stopwatch.elapsed >= timeout) {
      return SidikJariStatus.timeout;
    }

    await Future<void>.delayed(_sidikJariStatusPollInterval);
  }
}

const String _isiScriptOtomatis = r'''
$ErrorActionPreference = 'Stop'
$User = $env:SIDIK_USER
$Password = $env:SIDIK_PASS
$Nomor = $env:SIDIK_NOMOR
$Mode = $env:SIDIK_MODE
$WindowTimeoutSec = if ($env:SIDIK_WIN_TIMEOUT) { [int]$env:SIDIK_WIN_TIMEOUT } else { 10 }
$LoginTimeoutSec = if ($env:SIDIK_LOGIN_TIMEOUT) { [int]$env:SIDIK_LOGIN_TIMEOUT } else { 20 }

Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
$sig = @"
using System;
using System.Runtime.InteropServices;
public static class Fg {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
}
"@
Add-Type -TypeDefinition $sig

function Find-AfterWindow {
  Get-Process -Name After -ErrorAction SilentlyContinue |
    Where-Object { $_.MainWindowHandle -ne 0 } |
    Sort-Object { $_.MainWindowTitle -like '*Sidik Jari*' } -Descending |
    Select-Object -First 1
}

# After.exe memakai dua proses; pilih form login atau form nomor yang aktif.
function Find-AfterForm {
  foreach ($p in (Get-Process -Name After -ErrorAction SilentlyContinue |
    Where-Object { $_.MainWindowHandle -ne 0 })) {
    try {
      $r = [System.Windows.Automation.AutomationElement]::FromHandle($p.MainWindowHandle)
      $cond = New-Object System.Windows.Automation.PropertyCondition(
        [System.Windows.Automation.AutomationElement]::AutomationIdProperty, 'au')
      $found = $r.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $cond)
      if ($found -and $found.Current.IsEnabled) { return $p }
    } catch { }
  }
  foreach ($p in (Get-Process -Name After -ErrorAction SilentlyContinue |
    Where-Object { $_.MainWindowHandle -ne 0 })) {
    try {
      $r = [System.Windows.Automation.AutomationElement]::FromHandle($p.MainWindowHandle)
      $cond = New-Object System.Windows.Automation.PropertyCondition(
        [System.Windows.Automation.AutomationElement]::AutomationIdProperty, 'ao')
      $found = $r.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $cond)
      if ($found) { return $p }
    } catch { }
  }
  return (Find-AfterWindow)
}

function Get-Root($proc) {
  [System.Windows.Automation.AutomationElement]::FromHandle($proc.MainWindowHandle)
}
function Get-El($root, [string]$id) {
  $cond = New-Object System.Windows.Automation.PropertyCondition(
    [System.Windows.Automation.AutomationElement]::AutomationIdProperty, $id)
  $root.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $cond)
}
function Get-Texts($root) {
  $all = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)
  $out = @()
  foreach ($e in $all) {
    $n = $e.Current.Name
    if ($n -and $n.Length -gt 2) { $out += $n }
  }
  return $out
}
function Send-Text([string]$text) {
  $e = $text.Replace('(', '{(}').Replace(')', '{)}').Replace('+', '{+}').Replace('^', '{^}').Replace('%', '{%}').Replace('~', '{~}').Replace('{', '{{}').Replace('}', '{}}')
  [System.Windows.Forms.SendKeys]::SendWait($e)
}
function Activate-After($proc) {
  $hh = $proc.MainWindowHandle
  if ([Fg]::IsIconic($hh)) { [Fg]::ShowWindow($hh, 9) | Out-Null }
  [Fg]::SetForegroundWindow($hh) | Out-Null
  # AppActivate jauh lebih andal daripada SetForegroundWindow untuk proses
  # yang dijalankan dari background service/terminal.
  try {
    $sh = New-Object -ComObject WScript.Shell
    $sh.AppActivate($proc.Id) | Out-Null
  } catch { }
}

$deadline = (Get-Date).AddSeconds($WindowTimeoutSec)
$proc = $null
while ((Get-Date) -lt $deadline) {
  $proc = Find-AfterWindow
  if ($proc) { break }
}
if (-not $proc) { Write-Output 'STEP=WINDOW_NOT_FOUND'; exit 2 }

# Tunggu form aplikasi benar-benar siap (login atau sesi yang sudah aktif).
$deadline = (Get-Date).AddSeconds($WindowTimeoutSec)
$formSiap = $false
while ((Get-Date) -lt $deadline) {
  $proc = Find-AfterForm
  if ($proc) {
    $root = Get-Root $proc
    $loginButton = Get-El $root 'ao'
    $numberField = Get-El $root 'au'
    if ($loginButton -or ($numberField -and $numberField.Current.IsEnabled)) {
      $formSiap = $true
      break
    }
  }
}
if (-not $formSiap) { Write-Output 'STEP=FIELDS_NOT_FOUND'; exit 3 }
Write-Output ("STEP=WINDOW_OK " + $proc.MainWindowTitle)

$h = $proc.MainWindowHandle
if ([Fg]::IsIconic($h)) { [Fg]::ShowWindow($h, 9) | Out-Null }
[Fg]::SetForegroundWindow($h) | Out-Null

$root = Get-Root $proc
$editUser = Get-El $root 'am'
$editPass = Get-El $root 'an'
$btnLogin = Get-El $root 'ao'
$editNomor = Get-El $root 'au'
$radioId = if ($Mode -eq 'NIK') { 'as' } else { 'ar' }
$radio = Get-El $root $radioId

$sudahLogin = $false
if ($editNomor) { $sudahLogin = $editNomor.Current.IsEnabled }
if ($sudahLogin) {
  Write-Output 'STEP=FIELDS_OK'
  Write-Output 'STEP=SESSION_ACTIVE'
} elseif (-not $editUser -or -not $editPass -or -not $btnLogin) {
  Write-Output 'STEP=LOGIN_FIELDS_NOT_FOUND'
  exit 3
} else {
  Write-Output 'STEP=LOGIN_FIELDS_OK'
}

# Pre-flight 1: After.ini ideally punya WSURL. Tidak boleh memblokir alur —
# pada mesin tanpa WSURL proses tetap dicoba, jadi hanya dicatat sebagai warning.
$ini = Join-Path (Split-Path $proc.Path) 'After.ini'
if (Test-Path $ini) {
  $line = Select-String -Path $ini -Pattern '^\s*WSURL\s*=\s*(.*)$' | Select-Object -First 1
  $wsurl = ''
  if ($line -and $line.Matches.Count -gt 0) { $wsurl = $line.Matches[0].Groups[1].Value.Trim() }
  if ($wsurl -eq '') { Write-Output 'STEP=WARN_NO_SERVER' } else { Write-Output 'STEP=SERVER_OK' }
} else {
  Write-Output 'STEP=WARN_NO_INI'
}

# Pre-flight 2: reader sidik jari. Banner "Pastikan Mesin Fingerprint ..." bisa
# muncul sesaat, jadi hanya warning — penolakan asli dibaca dari teks UI akhir.
$readerProblem = ''
foreach ($t in (Get-Texts $root)) {
  if ($t -like '*Mesin Fingerprint*') { $readerProblem = $t; break }
}
if ($readerProblem -ne '') { Write-Output ("STEP=WARN_READER " + $readerProblem) } else { Write-Output 'STEP=READER_OK' }

if (-not $sudahLogin) {
  try {
    $editUser.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).SetValue($User)
    Write-Output 'STEP=USER_OK'
  } catch {
    Write-Output ("STEP=USER_FAIL " + $_.Exception.Message)
    exit 4
  }

  # Password: WPF PasswordBox menolak SetFocus saat window belum benar-benar aktif.
  # Coba beberapa strategi: (1) SetFocus langsung, (2) fokus username lalu TAB.
  $passOk = $false
  $lewatTab = $false
  for ($i = 0; $i -lt 8; $i++) {
    Activate-After $proc
    try {
      $editPass.SetFocus()
      $passOk = $true
      break
    } catch { }
    try {
      $editUser.SetFocus()
      [System.Windows.Forms.SendKeys]::SendWait('{TAB}')
      $passOk = $true
      $lewatTab = $true
      break
    } catch { }
  }
  if (-not $passOk) {
    Write-Output 'STEP=PASS_FAIL tidak bisa memfokuskan field password'
    exit 5
  }
  if ($lewatTab) { Write-Output 'STEP=PASS_VIA_TAB' }

  [System.Windows.Forms.SendKeys]::SendWait('^a')
  Send-Text $Password
  Write-Output 'STEP=PASS_OK'

  try {
    $btnLogin.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern).Invoke()
    Write-Output 'STEP=LOGIN_CLICKED'
  } catch {
    Write-Output ("STEP=LOGIN_FAIL " + $_.Exception.Message)
    exit 6
  }

  $deadline = (Get-Date).AddSeconds($LoginTimeoutSec)
  $siap = $false
  while ((Get-Date) -lt $deadline) {
    $proc = Find-AfterForm
    if (-not $proc) { Write-Output 'STEP=APP_CLOSED_DURING_LOGIN'; exit 7 }
    $root = Get-Root $proc
    $found = Get-El $root 'au'
    if ($found -and $found.Current.IsEnabled) { $siap = $true; break }
  }
  if (-not $siap) { Write-Output 'STEP=LOGIN_TIMEOUT'; exit 8 }
  $editNomor = Get-El $root 'au'
  Write-Output 'STEP=LOGIN_OK'
} else {
  Write-Output 'STEP=LOGIN_SKIPPED_SESSION_ACTIVE'
}

$editNomor = Get-El $root 'au'
if (-not $editNomor -or -not $editNomor.Current.IsEnabled) {
  Write-Output 'STEP=FIELDS_NOT_FOUND'
  exit 3
}
$radio = Get-El $root $radioId

if ($radio) {
  try {
    $sp = $radio.GetCurrentPattern([System.Windows.Automation.SelectionItemPattern]::Pattern)
    if (-not $sp.Current.IsSelected) { $sp.Select(); Write-Output ('STEP=MODE_SET ' + $Mode) }
    else { Write-Output 'STEP=MODE_OK' }
  } catch {
    Write-Output ("STEP=MODE_FAIL " + $_.Exception.Message)
  }
}

try {
  $editNomor = Get-El $root 'au'
  $editNomor.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).SetValue($Nomor)
  $editNomor.SetFocus()
  [System.Windows.Forms.SendKeys]::SendWait('{ENTER}')
  Write-Output 'STEP=NOMOR_OK'
} catch {
  Write-Output ("STEP=NOMOR_FAIL " + $_.Exception.Message)
  exit 9
}
exit 0
''';

const String _isiScriptStatus = r'''
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type @"
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public static class WndList {
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  public delegate bool EnumProc(IntPtr h, IntPtr l);
}
"@

$targets = @(Get-Process -Name After -ErrorAction SilentlyContinue |
  Where-Object { $_.MainWindowHandle -ne 0 } | ForEach-Object { $_.Id })
if ($targets.Count -eq 0) { Write-Output 'APP_CLOSED'; exit 1 }

$handles = New-Object System.Collections.ArrayList
$cb = [WndList+EnumProc]{
  param($h, $l)
  if ([WndList]::IsWindowVisible($h)) {
    $procId = 0
    [WndList]::GetWindowThreadProcessId($h, [ref]$procId) | Out-Null
    if ($targets -contains $procId) { $handles.Add($h) | Out-Null }
  }
  return $true
}
[WndList]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null

function Get-Teks($h) {
  $out = @()
  try {
    $root = [System.Windows.Automation.AutomationElement]::FromHandle($h)
    $all = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants,
      [System.Windows.Automation.Condition]::TrueCondition)
    foreach ($e in $all) {
      $n = $e.Current.Name
      if ($n -and $n.Length -gt 2) {
        if ($e.Current.IsOffscreen) { continue }
        $type = $e.Current.ControlType.ProgrammaticName
        if ($type -eq 'ControlType.ComboBoxItem') { continue }
        $out += $n
      }
    }
  } catch { }
  return $out
}

# Window utama = window yang memuat form login (AutomationId 'ao')
$mainTexts = @()
$dialogTexts = @()
foreach ($h in $handles) {
  $texts = Get-Teks $h
  $isMain = $false
  try {
    $root = [System.Windows.Automation.AutomationElement]::FromHandle($h)
    $cond = New-Object System.Windows.Automation.PropertyCondition(
      [System.Windows.Automation.AutomationElement]::AutomationIdProperty, 'ao')
    if ($root.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $cond)) { $isMain = $true }
  } catch { }
  if ($isMain) { $mainTexts = $texts } else { $dialogTexts += $texts }
}

$mainJoined = ($mainTexts | Select-Object -Unique) -join ' ~ '
$dialogJoined = ($dialogTexts | Select-Object -Unique) -join ' ~ '

$peringatan = ''
if ($mainJoined -like '*Mesin Fingerprint*') { $peringatan = 'Mesin Fingerprint belum terhubung' }

Write-Output ("DIALOG=" + $dialogJoined)
Write-Output ("MAIN=" + $mainJoined)
Write-Output ("PERINGATAN=" + $peringatan)
exit 0
''';

Future<String> _jalankanScriptPs({
  required String nama,
  required String isi,
  Map<String, String> environment = const {},
  bool periksaExitCode = false,
}) async {
  final file = File(
    '${Directory.systemTemp.path}${Platform.pathSeparator}$nama',
  );

  if (!file.existsSync() || file.lengthSync() != isi.length) {
    await file.writeAsString(isi, flush: true);
  }

  final arguments = [
    '-NoProfile',
    '-ExecutionPolicy',
    'Bypass',
    '-File',
    file.path,
  ];
  final result = await Process.run(
    'powershell.exe',
    arguments,
    environment: environment,
    runInShell: false,
  );

  if (periksaExitCode && result.exitCode != 0) {
    throw ProcessException(
      'powershell.exe',
      arguments,
      result.stderr.toString(),
      result.exitCode,
    );
  }

  return result.stdout.toString();
}

Future<String> _jalankanOcr() async {
  try {
    final output = await _jalankanScriptPs(
      nama: _namaScriptOcr,
      isi: _isiScriptOcr,
      periksaExitCode: true,
    );
    final trimmed = output.trim();
    if (trimmed.startsWith('OCR_TEXT=')) {
      return trimmed.substring('OCR_TEXT='.length).trim();
    }
    if (trimmed.startsWith('OCR_ERROR=')) {
      _logSidikJari('OCR error: ${trimmed.substring('OCR_ERROR='.length)}');
      return '';
    }
    return trimmed == 'OCR_EMPTY' ? '' : trimmed;
  } catch (e) {
    _logSidikJari("OCR error: $e");
    return '';
  }
}

class HasilOtomatis {
  final bool berhasil;
  final List<String> langkah;
  final String alasan;

  const HasilOtomatis({
    required this.berhasil,
    required this.langkah,
    required this.alasan,
  });
}

Future<HasilOtomatis> jalankanOtomatisSidikJari({
  required String username,
  required String password,
  required String nomor,
  required String tipe,
  int loginTimeoutDetik = 10,
}) async {
  try {
    final output = await _jalankanScriptPs(
      nama: _namaScriptOtomatis,
      isi: _isiScriptOtomatis,
      environment: {
        'SIDIK_USER': username,
        'SIDIK_PASS': password,
        'SIDIK_NOMOR': nomor,
        'SIDIK_MODE': tipe,
        'SIDIK_WIN_TIMEOUT': _sidikJariLaunchTimeout.inSeconds.toString(),
        'SIDIK_LOGIN_TIMEOUT': loginTimeoutDetik.toString(),
      },
    );

    final langkah = output
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.startsWith('STEP='))
        .toList();

    _logSidikJari("Otomasi UI: ${langkah.join(' | ')}");

    if (langkah.contains('STEP=NOMOR_OK')) {
      return HasilOtomatis(berhasil: true, langkah: langkah, alasan: '');
    }

    return HasilOtomatis(
      berhasil: false,
      langkah: langkah,
      alasan: _alasanDariLangkah(langkah),
    );
  } catch (e) {
    return HasilOtomatis(
      berhasil: false,
      langkah: const [],
      alasan: 'otomasi UI gagal dijalankan: $e',
    );
  }
}

String _alasanDariLangkah(List<String> langkah) {
  String? cari(String prefix) {
    for (final l in langkah) {
      if (l.startsWith(prefix)) {
        return l.substring(prefix.length).trim();
      }
    }
    return null;
  }

  if (cari('STEP=WINDOW_NOT_FOUND') != null) {
    return 'jendela aplikasi sidik jari tidak muncul';
  }
  if (cari('STEP=FIELDS_NOT_FOUND') != null) {
    return 'field login tidak ditemukan (versi aplikasi berubah?)';
  }
  if (cari('STEP=LOGIN_FIELDS_NOT_FOUND') != null) {
    return 'sesi login belum aktif tetapi field login tidak ditemukan';
  }
  if (cari('STEP=USER_FAIL') != null) return 'username gagal diisi';
  if (cari('STEP=PASS_FAIL') != null) return 'password gagal diisi';
  if (cari('STEP=LOGIN_FAIL') != null) return 'tombol login gagal ditekan';
  if (cari('STEP=APP_CLOSED_DURING_LOGIN') != null) {
    return 'aplikasi sidik jari tertutup saat login';
  }
  if (cari('STEP=LOGIN_TIMEOUT') != null) {
    return 'login ditolak (periksa akun VClaim dan jaringan)';
  }
  if (cari('STEP=NOMOR_FAIL') != null) return 'nomor gagal diisi';

  if (cari('STEP=WARN_NO_SERVER') != null) {
    return 'After.ini WSURL kosong (login tetap dicoba)';
  }
  if (cari('STEP=WARN_NO_INI') != null) {
    return 'After.ini tidak ditemukan';
  }
  if (cari('STEP=WARN_READER') != null) {
    return 'mesin fingerprint dilaporkan belum terhubung';
  }
  return 'langkah otomasi tidak lengkap';
}

class StatusSidikJari {
  final bool aplikasiTerbuka;
  final String dialog;
  final String windowUtama;
  final String peringatan;

  const StatusSidikJari({
    required this.aplikasiTerbuka,
    required this.dialog,
    required this.windowUtama,
    required this.peringatan,
  });
}

Future<StatusSidikJari> bacaStatusSidikJari({bool cobaOcr = true}) async {
  try {
    final output = await _jalankanScriptPs(
      nama: _namaScriptStatus,
      isi: _isiScriptStatus,
    );

    if (output.contains('APP_CLOSED')) {
      return const StatusSidikJari(
        aplikasiTerbuka: false,
        dialog: '',
        windowUtama: '',
        peringatan: '',
      );
    }

    final baris = output.split('\n').map((e) => e.trim()).toList();
    String ambil(String prefix) {
      for (final b in baris) {
        if (b.startsWith(prefix)) {
          return b.substring(prefix.length).replaceAll('~', ' ').trim();
        }
      }
      return '';
    }

    final dialog = ambil('DIALOG=');
    final windowUtama = ambil('MAIN=');
    final peringatan = ambil('PERINGATAN=');

    final teksUi = '$dialog $windowUtama $peringatan'.trim();
    final teksUiBersih = _rapikanTeks(teksUi);

    if (cobaOcr &&
        teksUiBersih.isNotEmpty &&
        !_mengandungTeksSukses(teksUiBersih)) {
      _logSidikJari(
        "Teks sukses belum terbaca dari UI Automation, mencoba OCR...",
      );
      final ocrText = await _jalankanOcr();
      if (ocrText.isNotEmpty) {
        _logSidikJari("OCR berhasil: ${_ringkasTeks(ocrText)}");
        return StatusSidikJari(
          aplikasiTerbuka: true,
          dialog: ocrText,
          windowUtama: '',
          peringatan: '',
        );
      }
      _logSidikJari(
        "OCR tidak menghasilkan teks; lanjut memantau UI Automation",
      );
    }

    return StatusSidikJari(
      aplikasiTerbuka: true,
      dialog: dialog,
      windowUtama: windowUtama,
      peringatan: peringatan,
    );
  } catch (e) {
    debugPrint("Gagal membaca status UI: $e");
    return const StatusSidikJari(
      aplikasiTerbuka: false,
      dialog: '',
      windowUtama: '',
      peringatan: '',
    );
  }
}

bool isWindowOpen(String windowTitle) {
  if (kIsWeb) {
    return false;
  }

  final pattern = windowTitle
      .toLowerCase()
      .replaceAll('.exe', '')
      .replaceAll('after', 'sidik jari');

  final script =
      '''
  \$pattern = '${_escapePowerShell(pattern)}'
  \$process = Get-Process | Where-Object {
    \$_.MainWindowHandle -ne 0 -and (
      \$_.MainWindowTitle -like "*\$pattern*" -or
      \$_.ProcessName -eq 'After'
    )
  } | Select-Object -First 1
  if (\$process) { exit 0 } else { exit 1 }
  ''';

  try {
    final result = Process.runSync('powershell.exe', [
      '-NoProfile',
      '-ExecutionPolicy',
      'Bypass',
      '-Command',
      script,
    ]);

    return result.exitCode == 0;
  } catch (e) {
    debugPrint("isWindowOpen error: $e");
    return false;
  }
}

Future<bool> focusWindow(String windowTitle) async {
  if (kIsWeb) {
    debugPrint('Fokus window tidak tersedia di web');
    return false;
  }

  final pattern = windowTitle
      .toLowerCase()
      .replaceAll('.exe', '')
      .replaceAll('after', 'sidik jari');

  final script =
      '''
  \$source = @"
  using System;
  using System.Runtime.InteropServices;
  public static class Win32 {
    [DllImport("user32.dll")]
    public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")]
    public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
    [DllImport("user32.dll")]
    public static extern bool IsIconic(IntPtr hWnd);
  }
  "@
  Add-Type -TypeDefinition \$source
  \$pattern = '${_escapePowerShell(pattern)}'
  \$process = Get-Process | Where-Object {
    \$_.MainWindowHandle -ne 0 -and (
      \$_.MainWindowTitle -like "*\$pattern*" -or
      \$_.ProcessName -eq 'After'
    )
  } | Select-Object -First 1

  if (\$process) {
    \$handle = \$process.MainWindowHandle
    if ([Win32]::IsIconic(\$handle)) {
      [Win32]::ShowWindow(\$handle, 9) | Out-Null
    }
    [Win32]::SetForegroundWindow(\$handle) | Out-Null
    exit 0
  }
  exit 1
  ''';

  try {
    final result = await Process.run('powershell.exe', [
      '-NoProfile',
      '-ExecutionPolicy',
      'Bypass',
      '-Command',
      script,
    ]);
    return result.exitCode == 0;
  } catch (e) {
    debugPrint("focusWindow error: $e");
    return false;
  }
}

void sendVirtualKey(int keyCode) {
  final key = switch (keyCode) {
    vkReturn => '{ENTER}',
    vkTab => '{TAB}',
    _ => null,
  };

  if (key == null) {
    debugPrint('Key tidak didukung: $keyCode');
    return;
  }

  unawaited(sendKeySequence([key]));
}

void sendKeys(String text) {
  if (text.isEmpty) {
    return;
  }
  unawaited(sendKeySequence([text]));
}

void pressEnter() => sendVirtualKey(vkReturn);
void pressTab() => sendVirtualKey(vkTab);

String _escapeSendKeysText(String text) {
  final buffer = StringBuffer();
  for (final rune in text.runes) {
    final char = String.fromCharCode(rune);
    if ('+^%~(){}[]'.contains(char)) {
      buffer.write('{$char}');
    } else {
      buffer.write(char);
    }
  }
  return buffer.toString();
}

Future<void> sendKeySequence(List<String> keys, {int jedaMs = 0}) async {
  if (kIsWeb || keys.isEmpty) {
    return;
  }

  final buffer = StringBuffer('Add-Type -AssemblyName System.Windows.Forms\n');
  for (final key in keys) {
    buffer.writeln(
      "[System.Windows.Forms.SendKeys]::SendWait('${_escapePowerShell(key)}')",
    );
  }

  try {
    await Process.run('powershell.exe', [
      '-NoProfile',
      '-ExecutionPolicy',
      'Bypass',
      '-Command',
      buffer.toString(),
    ]);
  } catch (e) {
    debugPrint("sendKeySequence error: $e");
  }
}

Future<void> sendAutoLogin({
  required String username,
  required String password,
}) async {
  await sendKeySequence([
    _escapeSendKeysText(username),
    '{TAB}',
    _escapeSendKeysText(password),
    '{ENTER}',
  ]);
}

final ValueNotifier<String> sidikJariProgressText = ValueNotifier<String>(
  'Memproses Frista',
);

Future<void> Function() showSidikJariProgress(BuildContext context) {
  VoidCallback? closer;
  sidikJariProgressText.value = 'Memproses Frista';

  showGeneralDialog(
    context: context,
    barrierDismissible: false,
    barrierLabel: "Memproses sidik jari",
    barrierColor: Colors.black.withValues(alpha: 0.45),
    pageBuilder: (dialogContext, _, _) {
      closer = () {
        if (Navigator.of(dialogContext).canPop()) {
          Navigator.of(dialogContext).pop();
        }
      };
      return Center(
        child: Container(
          width: MediaQuery.of(dialogContext).size.width * 0.8,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LoadingAnimationWidget.fourRotatingDots(
                color: const Color(0xFF0ABF68),
                size: 40,
              ),
              const SizedBox(height: 16),
              ValueListenableBuilder<String>(
                valueListenable: sidikJariProgressText,
                builder: (ctx, value, _) => Text(
                  value,
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              ValueListenableBuilder<String>(
                valueListenable: sidikJariProgressText,
                builder: (ctx, value, _) => Text(
                  value.toLowerCase().contains('frista')
                      ? "Mohon tunggu, proses berlanjut di aplikasi Frista."
                      : "Mohon takeover dan letakkan sidik jari pada reader.",
                  textAlign: TextAlign.center,
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      );
    },
    transitionBuilder: (context, anim, _, child) {
      return Opacity(opacity: anim.value, child: child);
    },
    transitionDuration: const Duration(milliseconds: 200),
  );

  return () async {
    closer?.call();
  };
}

String lastSidikJariReason = '';
String lastFristaReason = '';

String maskNomorLog(String? nomor) {
  final value = (nomor ?? '').trim();
  if (value.length < 8) return value;
  return "${value.substring(0, 4)}****${value.substring(value.length - 4)}";
}

String maskUserLog(String? user) {
  final value = (user ?? '').trim();
  if (value.isEmpty) return '-';
  if (value.length <= 3) return '${value[0]}**';
  final tengah = '*' * (value.length - 3);
  return '${value.substring(0, 2)}$tengah${value[value.length - 1]}';
}

Future<bool> openExeFromMap(
  BuildContext context,
  Map<String, dynamic> pasien, {
  bool tampilkanToast = true,
}) async {
  final nomor = pasien["nomor"]?.toString().trim() ?? "";

  if (nomor.isEmpty) {
    TopToast.error(context, "Nomor tidak boleh kosong!");
    return false;
  }

  if (!isBpjs(nomor) && !isNik(nomor)) {
    TopToast.error(context, "Nomor harus 13 digit (BPJS)");
    return false;
  }

  debugPrint("Nomor dipakai: $nomor");

  try {
    return await openExe(context, nomor, tampilkanToast: tampilkanToast);
  } catch (e) {
    debugPrint("openExeFromMap error: $e");
    if (context.mounted) {
      TopToast.error(context, "Gagal membuka aplikasi BPJS");
    }
    return false;
  }
}

Future<bool> openExe(
  BuildContext context,
  String noPeserta, {
  bool tampilkanToast = true,
}) async {
  lastSidikJariReason = '';
  lastFristaReason = '';

  void gagal(String alasan, [String? pesan]) {
    lastSidikJariReason = '$alasan${pesan != null ? ' ($pesan)' : ''}';
    _logSidikJari("GAGAL: $lastSidikJariReason");
    if (tampilkanToast && context.mounted) {
      TopToast.error(
        context,
        pesan == null
            ? "Sidik jari gagal diproses. Silakan coba lagi."
            : "$pesan Silakan coba lagi.",
      );
    }
  }

  if (kIsWeb) {
    if (context.mounted) {
      TopToast.error(context, 'Fitur ini hanya tersedia di aplikasi desktop');
    }
    return false;
  }

  try {
    _logSidikJari(
      "Mulai proses | nomor=${maskNomorLog(noPeserta)} | app=${Directory.current.path}",
    );
    _logSidikJari("Log file: ${_resolusiLogFile().path}");

    final nomor = normalizeNomor(noPeserta);
    final tipe = detectNomorType(nomor);

    final swAkun = Stopwatch()..start();
    final akun = await _ambilAkunVclaim();
    _logSidikJari("Ambil akun VClaim (${swAkun.elapsedMilliseconds} ms)");
    if (!akun.berhasil) {
      gagal(akun.alasan, "Data akun VClaim tidak dapat diakses.");
      return false;
    }
    _logSidikJari("Login otomatis memakai user=${maskUserLog(akun.username)}");

    sidikJariProgressText.value = 'Memproses Frista';
    _logSidikJari("Memulai verifikasi Frista");
    final fristaBerhasil = await _verifikasiFrista(
      username: akun.username,
      password: akun.password,
      nomor: nomor,
    );
    if (fristaBerhasil) {
      _logSidikJari(
        "Frista sukses (Peserta telah terdaftar Hari ini / sudah terdaftar), lanjut SEP",
      );
      return true;
    }

    /* Sidik jari dinonaktifkan sementara — hanya Frista yang digunakan.
       Kode sidik jari tetap disimpan (tidak dihapus) di bawah ini.
    final alasanFrista = lastFristaReason.isEmpty
        ? 'Frista tidak berhasil memverifikasi peserta'
        : lastFristaReason;
    _logSidikJari("$alasanFrista; lanjut mencoba sidik jari");
    sidikJariProgressText.value = 'Memproses sidik jari';

    for (var percobaan = 1; percobaan <= _maxSidikJariAttempts; percobaan++) {
      Process? process;
      _logSidikJari("Percobaan sidik jari $percobaan/$_maxSidikJariAttempts");

      final sudahBerjalan = await isSidikJariRunning();
      if (sudahBerjalan) {
        _logSidikJari(
          "PERINGATAN: After.exe sudah berjalan dari sesi sebelumnya, "
          "nomor dikirim ke window yang ada",
        );
      } else {
        if (!File(sidikJariExePath).existsSync()) {
          lastSidikJariReason =
              '$alasanFrista; sidik jari gagal: aplikasi sidik jari tidak ditemukan';
          _logSidikJari("GAGAL verifikasi Frista dan sidik jari: $lastSidikJariReason");
          if (tampilkanToast && context.mounted) {
            TopToast.error(context, lastSidikJariReason);
          }
          return false;
        }

        process = await Process.start(
          sidikJariExePath,
          [],
          runInShell: false,
          mode: ProcessStartMode.normal,
        );
        _logSidikJari(
          "After.exe dijalankan (pid=${process.pid}), menunggu proses muncul",
        );

        final muncul = await waitUntil(
          isSidikJariRunning,
          timeout: _sidikJariLaunchTimeout,
        );

        if (!muncul) {
          lastSidikJariReason =
              "proses tidak muncul dalam ${_sidikJariLaunchTimeout.inSeconds} dtk";
          _logSidikJari("GAGAL percobaan $percobaan: $lastSidikJariReason");
          await _bersihkanDanMinimalkanSidikJari();
          if (percobaan < _maxSidikJariAttempts) {
            continue;
          }
          break;
        }
      }

      final swOto = Stopwatch()..start();
      final hasilOto = await jalankanOtomatisSidikJari(
        username: akun.username!,
        password: akun.password!,
        nomor: nomor,
        tipe: tipe,
      );
      _logSidikJari("Otomasi UI selesai (${swOto.elapsedMilliseconds} ms)");

      var sukses = hasilOto.berhasil;
      if (!sukses && hasilOto.alasan.contains('field login tidak ditemukan')) {
        _logSidikJari("Fallback ke input keyboard");
        if (!context.mounted) {
          return false;
        }
        sukses = await _jalankanViaKetik(
          context: context,
          username: akun.username!,
          password: akun.password!,
          nomor: nomor,
        );
      }

      if (!sukses) {
        final masihBerjalan = await isSidikJariRunning();
        if (!masihBerjalan) {
          lastSidikJariReason = hasilOto.alasan.isEmpty
              ? 'aplikasi sidik jari menutup diri saat otomasi'
              : 'aplikasi sidik jari menutup diri saat otomasi (${hasilOto.alasan})';
          _logSidikJari("GAGAL percobaan $percobaan: $lastSidikJariReason");
          await _bersihkanDanMinimalkanSidikJari();
          if (percobaan < _maxSidikJariAttempts) {
            continue;
          }
          break;
        }
        lastSidikJariReason = hasilOto.alasan.isEmpty
            ? 'otomasi sidik jari gagal'
            : hasilOto.alasan;
        _logSidikJari("GAGAL percobaan $percobaan: $lastSidikJariReason");
        await _bersihkanDanMinimalkanSidikJari();
        if (percobaan < _maxSidikJariAttempts) {
          continue;
        }
        break;
      }

      if (process == null) {
        _logSidikJari("Dipantau proses yang sudah berjalan sebelumnya");
      }

      final swTunggu = Stopwatch()..start();
      final status = await waitSidikJariSelesai(_sidikJariExitTimeout);
      _logSidikJari(
        "Status setelah ${swTunggu.elapsed.inSeconds} detik: $status",
      );

      switch (status) {
        case SidikJariStatus.selesai:
          _logSidikJari("Sidik jari terverifikasi dari UI aplikasi");
          return true;
        case SidikJariStatus.popupError:
          lastSidikJariReason =
              "ditolak aplikasi: ${lastTeksSidikJari ?? 'pesan tidak terbaca'}";
          _logSidikJari("GAGAL percobaan $percobaan: $lastSidikJariReason");
          await _bersihkanDanMinimalkanSidikJari();
          if (percobaan < _maxSidikJariAttempts) {
            continue;
          }
          break;
        case SidikJariStatus.timeout:
          final durasiTunggu = _sidikJariExitTimeout.inMinutes > 0
              ? "${_sidikJariExitTimeout.inMinutes} menit"
              : "${_sidikJariExitTimeout.inSeconds} detik";
          lastSidikJariReason =
              "belum selesai dalam $durasiTunggu"
              "${lastTeksSidikJari != null && lastTeksSidikJari != 'teks UI tidak terbaca' ? ' ($lastTeksSidikJari)' : ''}";
          _logSidikJari("GAGAL percobaan $percobaan: $lastSidikJariReason");
          await _bersihkanDanMinimalkanSidikJari();
          if (percobaan < _maxSidikJariAttempts) {
            continue;
          }
          break;
      }
    }

    final alasanSidikJari = lastSidikJariReason.isEmpty
        ? 'sidik jari gagal diproses'
        : lastSidikJariReason;
    lastSidikJariReason =
        '$alasanFrista; sidik jari juga gagal: $alasanSidikJari';
    _logSidikJari("GAGAL verifikasi Frista dan sidik jari: $lastSidikJariReason");
    if (tampilkanToast && context.mounted) {
      TopToast.error(
        context,
        "Frista dan sidik jari gagal. $lastSidikJariReason",
      );
    }
    return false;
    */
    lastSidikJariReason = lastFristaReason.isEmpty
        ? 'Frista tidak berhasil memverifikasi peserta (sidik jari dinonaktifkan)'
        : lastFristaReason;
    _logSidikJari("GAGAL verifikasi Frista (sidik jari dinonaktifkan): $lastSidikJariReason");
    if (tampilkanToast && context.mounted) {
      TopToast.error(context, lastSidikJariReason);
    }
    return false;
  } catch (e) {
    lastSidikJariReason = [
      if (lastFristaReason.isNotEmpty) lastFristaReason,
      'error tidak terduga saat verifikasi: $e',
    ].join('; ');
    _logSidikJari("GAGAL: $lastSidikJariReason");
    return false;
  }
}

class _AkunVclaim {
  final bool berhasil;
  final String? username;
  final String? password;
  final String alasan;

  const _AkunVclaim({
    required this.berhasil,
    this.username,
    this.password,
    required this.alasan,
  });
}

Future<_AkunVclaim> _ambilAkunVclaim() async {
  try {
    final accounts = await VclaimApiService.getVclaimAccounts();
    if (accounts.isEmpty) {
      return const _AkunVclaim(berhasil: false, alasan: 'akun VClaim kosong');
    }
    final a = accounts.first;
    if (a.username.isEmpty || a.password.isEmpty) {
      return const _AkunVclaim(
        berhasil: false,
        alasan: 'akun VClaim tidak lengkap',
      );
    }
    return _AkunVclaim(
      berhasil: true,
      username: a.username,
      password: a.password,
      alasan: '',
    );
  } catch (e) {
    _logSidikJari("Exception API akun: $e");
    return const _AkunVclaim(
      berhasil: false,
      alasan: 'API akun tidak dapat diakses',
    );
  }
}

Future<bool> _verifikasiFrista({
  String? username,
  String? password,
  String? nomor,
}) async {
  sidikJariProgressText.value = 'Memproses Frista';
  final sep = Platform.pathSeparator;
  final resultFile = File(
    '${Directory.systemTemp.path}${sep}frista_result_${DateTime.now().millisecondsSinceEpoch}.txt',
  );
  try {
    if (!File(fristaExePath).existsSync()) {
      lastFristaReason = 'Frista.exe tidak ditemukan';
      _logSidikJari("$lastFristaReason: $fristaExePath");
      return false;
    }

    final appDir = Directory.current.path;
    if (resultFile.existsSync()) resultFile.deleteSync();

    final scriptCandidates = <String>[
      '$appDir${sep}python_scripts${sep}frista_automation.py',
      '$appDir${sep}data${sep}python_scripts${sep}frista_automation.py',
    ];
    String? scriptPath;
    for (final p in scriptCandidates) {
      if (File(p).existsSync()) {
        scriptPath = p;
        break;
      }
    }
    if (scriptPath == null) {
      lastFristaReason = 'Script otomasi Frista tidak ditemukan';
      _logSidikJari("$lastFristaReason, lanjut ke sidik jari");
      return false;
    }

    final pythonCandidates = <String>[
      '$appDir${sep}data${sep}python${sep}python.exe',
      '$appDir${sep}python_runtime${sep}python.exe',
      '$appDir${sep}data${sep}flutter_assets${sep}python_runtime${sep}python.exe',
      'python',
      'py',
    ];

    var fristaTriggered = false;
    for (final py in pythonCandidates) {
        final pyOk = py == 'python' || py == 'py' || File(py).existsSync();
        if (!pyOk) continue;
        try {
          await Process.start(
            py,
            [
              scriptPath,
              '--frista',
              if (username != null && username.isNotEmpty) ...[
                '--username',
                username,
              ],
              if (password != null && password.isNotEmpty) ...[
                '--password',
                password,
              ],
              if (nomor != null && nomor.isNotEmpty) ...['--nomor', nomor],
              '--result-file',
              resultFile.path,
            ],
            runInShell: false,
            workingDirectory: File(scriptPath).parent.path,
            mode: ProcessStartMode.normal,
          );
          _logSidikJari(
            "Frista dibuka+auto-login via frista_automation.py ($py, $scriptPath, nomor=${maskNomorLog(nomor)})",
          );
          fristaTriggered = true;
          break;
        } catch (e) {
          _logSidikJari("Gagal jalankan otomasi Frista ($py): $e");
        }
    }
    if (fristaTriggered) {
        Future<void>.delayed(const Duration(milliseconds: 800), () async {
          try {
            final r = await Process.run('tasklist', [
              '/FI',
              'IMAGENAME eq Frista.exe',
            ]);
            if (!r.stdout.toString().toLowerCase().contains('frista.exe')) {
              await Process.start(
                fristaExePath,
                [],
                runInShell: false,
                mode: ProcessStartMode.normal,
              );
              _logSidikJari(
                "Frista.exe dibuka (fallback, script tidak menampilkan window)",
              );
            }
          } catch (_) {}
        });

        final deadline = DateTime.now().add(const Duration(seconds: 200));
        while (DateTime.now().isBefore(deadline)) {
          if (resultFile.existsSync()) {
            final content = resultFile.readAsStringSync().trim();
            if (content == 'SUCCESS') {
              lastFristaReason = '';
              _logSidikJari(
                "Frista: Peserta telah terdaftar hari ini / sudah terdaftar (sukses)",
              );
              return true;
            }
            if (content == 'FAILED') {
              lastFristaReason =
                  'Frista gagal: teks validasi tidak cocok '
                  '(harus "Peserta telah terdaftar hari ini" / "Peserta sudah terdaftar")';
              _logSidikJari(lastFristaReason);
              return false;
            }
          }
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
        lastFristaReason =
            'Frista gagal: teks sukses tidak ditemukan sebelum batas waktu';
        _logSidikJari("Frista: $lastFristaReason");
        return false;
    }
    lastFristaReason = 'Gagal menjalankan otomasi Frista';
    _logSidikJari("$lastFristaReason, lanjut ke sidik jari");
    return false;
  } catch (e) {
    lastFristaReason = 'Gagal menjalankan Frista: $e';
    _logSidikJari(lastFristaReason);
    return false;
  } finally {
    try {
      if (resultFile.existsSync()) resultFile.deleteSync();
    } catch (e) {
      _logSidikJari("Gagal menghapus file hasil Frista: $e");
    }
  }
}

Future<bool> _jalankanViaKetik({
  required BuildContext context,
  required String username,
  required String password,
  required String nomor,
}) async {
  await focusWindow(sidikJariExePath);
  await sendAutoLogin(username: username, password: password);
  if (!context.mounted) {
    return false;
  }
  await sendNoPeserta(context, nomor);
  return true;
}

String detectNomorType(String nomor) {
  if (isBpjs(nomor)) return "BPJS";
  if (isNik(nomor)) return "NIK";
  return "UNKNOWN";
}

bool isBpjs(String nomor) {
  String cleanNomor = nomor.replaceAll(RegExp(r'[^\d]'), '');
  return cleanNomor.length == 13;
}

bool isNik(String nomor) {
  String cleanNomor = nomor.replaceAll(RegExp(r'[^\d]'), '');
  return cleanNomor.length == 16;
}

String normalizeNomor(String nomor) {
  return nomor.replaceAll(RegExp(r'[^\d]'), '');
}

Future<void> sendNoPeserta(BuildContext context, String nomor) async {
  try {
    String normalizedNomor = normalizeNomor(nomor);
    String tipe = detectNomorType(normalizedNomor);

    if (tipe == "UNKNOWN") {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Nomor harus 13 digit (BPJS) atau 16 digit (NIK)',
              style: TextStyle(fontSize: 14),
            ),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 2),
          ),
        );
      }

      if (await isSidikJariRunning()) {
        await _bersihkanDanMinimalkanSidikJari();
      }
      return;
    }

    await focusWindow(sidikJariExePath);

    final keys = <String>[
      for (int i = 0; i < 5; i++) "{ESC}",
      "{TAB}",
      for (int i = 0; i < 10; i++) "+{TAB}",
      if (tipe == "BPJS") ...[
        "{TAB}",
        "{TAB}",
        " ",
      ] else if (tipe == "NIK") ...[
        "{TAB}",
        "{TAB}",
        "{TAB}",
        " ",
      ],
      "{TAB}",
      "{HOME}",
      "+{END}",
      "{DELETE}",
      normalizedNomor,
      "{ENTER}",
    ];

    await sendKeySequence(keys);
  } catch (e) {
    debugPrint("sendNoPeserta error: $e");
  }
}
