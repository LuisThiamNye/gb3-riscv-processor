@cd ..\processor

@set BUILD_DIR=..\build
@set CPU_DIR=.
@rem mkdir %BUILD_DIR%

@call \installs\yosys\environment.bat
yosys -q -l %BUILD_DIR%\yosys_output.txt %CPU_DIR%\yscripts\sail.ys  || goto :error

C:\installs\nextpnr\Release\nextpnr-ice40 --up5k --package uwg30 --json %BUILD_DIR%/sail.json --pcf %CPU_DIR%/pcf/sail.pcf --asc %BUILD_DIR%/sail.asc -q -l %BUILD_DIR%/nextpnr_log.txt --parallel-refine --threads 8 %*  || goto :error

:error