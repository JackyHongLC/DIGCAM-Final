$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
$bin='C:\Xilinx\Vitis_HLS\2020.2\tps\win64\msys64\mingw64\bin'
$env:PATH="$bin;$env:PATH"
$src='DIGCAM/SYSLEVEL'
New-Item -ItemType Directory -Force win | Out-Null
gcc -dumpversion
foreach ($mode in 'codec','optimized'){
    $code=if($mode -eq 'codec'){"$src/codec.c"}else{'optimized.c'}
    gcc -O2 -fsigned-char -I $src "$src/main.c" "$src/ccd.c" "$src/ccdpp.c" "$src/cntrl.c" $code "$src/uat.c" -o "win/$mode.exe"
    if($LASTEXITCODE){throw 'gcc'}
    & "./win/$mode.exe" x "win/$mode.txt" ../image.txt
    if($LASTEXITCODE){throw 'run'}
    python -E -c "a=open('../uat_out.txt').read().split(); assert len(a)==16384 and a==open('win/$mode.txt').read().split(); print('$mode PASS 16384')"
    if($LASTEXITCODE){throw 'compare'}
}
