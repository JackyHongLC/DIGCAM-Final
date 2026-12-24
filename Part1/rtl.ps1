$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
$bin='C:\Xilinx\Vivado\2020.2\bin'
New-Item -Force -ItemType Directory simcheck | Out-Null
Set-Location simcheck
& "$bin\xvlog.bat" -i ../TCore20 ../tb.v ../TCore20/rtl/core/e203_exu_decode.v ../TCore20/rtl/core/e203_exu_alu_dpath.v ../TCore20/rtl/general/sirv_gnrl_dffs.v
if ($LASTEXITCODE) {throw 'xvlog'}
& "$bin\xelab.bat" tb -s test
if ($LASTEXITCODE) {throw 'xelab'}
& "$bin\xsim.bat" test -runall
if ($LASTEXITCODE -or !(Select-String -Path xsim.log -Pattern 'PASS E203')) {throw 'RTL check failed'}



