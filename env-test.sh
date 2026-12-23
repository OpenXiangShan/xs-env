# This script will check if XiangShan develop environment has been setup correctly

set -euo pipefail

# Setup XiangShan environment variables
source ./env.sh
# OPTIONAL: export them to .bashrc

# NutShell uses similiar develop environment, we use it to test
# if develop environment has been setup correctly
export NOOP_HOME=$(pwd)/NutShell

# Print version info for verification
echo "$(which gcc): $(gcc --version | head -n 1)"
echo "$(which clang): $(clang --version | head -n 1)"
echo "$(which java): $(java --version | head -n 1)"
echo "$(which verilator): $(verilator --version | head -n 1)"
echo "$(which gsim): $(gsim --version | head -n 1)"
# GRHSIM v0.3.0 requires Python 3.10 or newer.
if python3 -c 'import sys; sys.exit(sys.version_info < (3, 10))'; then
    echo "$(which grhsim): $(grhsim --version | head -n 1)"
    grhsim-coverage --help >/dev/null
fi

# test NEMU compile
cd ${NEMU_HOME}
make riscv64-nutshell-ref_defconfig
make

# Compile processor project
cd ${NOOP_HOME}
make init
make clean
# test if mill & Chisel has been installed correctlly
make verilog
# test if verilator has been installed correctlly
make emu
# test verilator simulation
./build/emu -b 0 -e 0 -i ./ready-to-run/microbench.bin
