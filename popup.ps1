Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# Win32 methods to disable Close button
$signature = @"
using System;
using System.Runtime.InteropServices;
public static class NativeMethods {
  [DllImport("user32.dll")] public static extern IntPtr GetSystemMenu(IntPtr hWnd, bool bRevert);
  [DllImport("user32.dll")] public static extern bool EnableMenuItem(IntPtr hMenu, uint uIDEnableItem, uint uEnable);
  public const uint SC_CLOSE = 0xF060;
  public const uint MF_BYCOMMAND = 0x00000000;
  public const uint MF_GRAYED = 0x00000001;
}
"@
Add-Type $signature

# Predefined unlock code
$unlockCode = "6295"   # <-- change this to your secret

# Path to Startup shortcut
$shortcutPath = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup\Popup.lnk"

# Ensure shortcut exists (creates if missing)
if (-not (Test-Path $shortcutPath)) {
    $WshShell = New-Object -ComObject WScript.Shell
    $shortcut = $WshShell.CreateShortcut($shortcutPath)
    $shortcut.TargetPath = "powershell.exe"
    $shortcut.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    $shortcut.Save()
}

# Build form
$form = New-Object System.Windows.Forms.Form
$form.Text = "Locked"
$form.FormBorderStyle = 'FixedSingle'
$form.TopMost = $true
$form.StartPosition = 'CenterScreen'
$form.WindowState = 'Maximized'
$form.ControlBox = $true
$form.MinimizeBox = $false
$form.MaximizeBox = $false

# Instruction label and input
$lbl = New-Object System.Windows.Forms.Label
$lbl.Text = "Enter unlock code to continue"
$lbl.AutoSize = $true
$lbl.Font = New-Object System.Drawing.Font("Segoe UI",16)
$lbl.Location = New-Object System.Drawing.Point(20,20)
$form.Controls.Add($lbl)

$txt = New-Object System.Windows.Forms.TextBox
$txt.UseSystemPasswordChar = $true
$txt.Width = 300
$txt.Location = New-Object System.Drawing.Point(20,60)
$form.Controls.Add($txt)

$btn = New-Object System.Windows.Forms.Button
$btn.Text = "Verify"
$btn.Location = New-Object System.Drawing.Point(330,58)
$form.Controls.Add($btn)

# Disable Close (X) via system menu
$hwnd = $form.Handle
$hMenu = [NativeMethods]::GetSystemMenu($hwnd, $false)
[NativeMethods]::EnableMenuItem($hMenu, [NativeMethods]::SC_CLOSE, [NativeMethods]::MF_BYCOMMAND -bor [NativeMethods]::MF_GRAYED) | Out-Null

# Prevent closing unless code matches
$form.add_FormClosing({
    param($sender,$e)
    if ($txt.Text -ne $unlockCode) {
        $e.Cancel = $true
        [System.Windows.Forms.MessageBox]::Show("Enter the correct code to close this window.","Locked",[System.Windows.Forms.MessageBoxButtons]::OK,[System.Windows.Forms.MessageBoxIcon]::Warning) | Out-Null
    }
})

# Unlock button handler
$btn.Add_Click({
    if ($txt.Text -eq $unlockCode) {
        # Delete the startup shortcut so script won't run again
        if (Test-Path $shortcutPath) {
            Remove-Item $shortcutPath -Force
        }
        $form.Close()
    } else {
        [System.Windows.Forms.MessageBox]::Show("Incorrect code.","Error",[System.Windows.Forms.MessageBoxButtons]::OK,[System.Windows.Forms.MessageBoxIcon]::Error) | Out-Null
    }
})

# Disable Alt+F4 and add hidden bypass key
$form.KeyPreview = $true
$form.Add_KeyDown({
    param($s,$ke)
    if ($ke.Alt -and $ke.KeyCode -eq [System.Windows.Forms.Keys]::F4) {
        $ke.Handled = $true
    }
    # Hidden bypass: Ctrl+Shift+Q
    if ($ke.Control -and $ke.Shift -and $ke.KeyCode -eq [System.Windows.Forms.Keys]::Q) {
        if (Test-Path $shortcutPath) {
            Remove-Item $shortcutPath -Force
        }
        $form.Close()
    }
})

[System.Windows.Forms.Application]::Run($form)
