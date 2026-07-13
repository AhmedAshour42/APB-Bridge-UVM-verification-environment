# RTL
$ROOT_DIR/design/APB_slave.v

# Package MUST come FIRST (before anything that imports it)
# Note: apb_pkg.sv already `includes APB_if.sv internally, so the
# interface is NOT listed separately here — doing so would double-compile it.
$ROOT_DIR/tb/apb_pkg.sv


# Include directory for package includes
+incdir+$ROOT_DIR/tb

# Top (includes all other classes)
$ROOT_DIR/tb/tb_top.sv
