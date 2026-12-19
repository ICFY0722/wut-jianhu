#Requires -Version 7.2
# Compile against the desktop .NET Framework provided with Windows. No SDK,
# global project files, NuGet restore or development-machine paths in the EXE.
param(
    [Parameter(Mandatory)][string] $OutputFile,
    [Parameter(Mandatory)][string] $Checksums
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = Split-Path -Parent $PSScriptRoot
$framework = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319'
$refs = [Microsoft.CodeAnalysis.MetadataReference[]] @(
    foreach ($name in 'mscorlib', 'System', 'System.Core', 'System.Drawing', 'System.Windows.Forms') {
        [Microsoft.CodeAnalysis.MetadataReference]::CreateFromFile((Join-Path $framework "$name.dll"))
    }
)
$text = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'Jianhu.cs'))
$syntax = [Microsoft.CodeAnalysis.CSharp.CSharpSyntaxTree]::ParseText($text)
$opts = [Microsoft.CodeAnalysis.CSharp.CSharpCompilationOptions]::new(
    [Microsoft.CodeAnalysis.OutputKind]::WindowsApplication)
$opts = $opts.WithOptimizationLevel([Microsoft.CodeAnalysis.OptimizationLevel]::Release).
    WithDeterministic($true).WithPlatform([Microsoft.CodeAnalysis.Platform]::X64)
$app = [Microsoft.CodeAnalysis.CSharp.CSharpCompilation]::Create(
    'Jianhu', [Microsoft.CodeAnalysis.SyntaxTree[]] @($syntax), $refs, $opts)
$files = [Microsoft.CodeAnalysis.ResourceDescription[]] @(
    [Microsoft.CodeAnalysis.ResourceDescription]::new('files.sha256', { [IO.File]::OpenRead($Checksums) }, $false)
    [Microsoft.CodeAnalysis.ResourceDescription]::new('plaza.jpg', { [IO.File]::OpenRead((Join-Path $root 'docs/images/plaza.jpg')) }, $false)
)
$icon = [IO.File]::OpenRead((Join-Path $root 'game/ui/wave.ico'))
$manifest = [IO.File]::OpenRead((Join-Path $PSScriptRoot 'Jianhu.manifest'))
$win32 = $app.CreateDefaultWin32Resources($true, $false, $manifest, $icon)
$exe = [IO.File]::Open($OutputFile, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write)
try {
    $result = $app.Emit($exe, $null, $null, $win32, $files, $null, [Threading.CancellationToken]::None)
    foreach ($message in $result.Diagnostics) { Write-Output $message.ToString() }
    if (-not $result.Success) { throw 'Launcher compilation failed.' }
} finally {
    $exe.Dispose()
    $win32.Dispose()
    $manifest.Dispose()
    $icon.Dispose()
}
Write-Output ("Built Jianhu.exe with Roslyn " + $app.GetType().Assembly.GetName().Version)
