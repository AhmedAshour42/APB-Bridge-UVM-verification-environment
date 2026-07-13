# =============================================================================
# Verdi Wave Configuration — APB Testbench
# =============================================================================
# Usage: verdi -ssf waves.fsdb -2001 -play verdi_waves_apb.tcl
# =============================================================================

after 3000 {

    set wvWin [wvGetCurrentWindow]
    set trWin [srcGetCurrentWindow]

    # =========================================================================
    # Signal Definitions - Using exact paths from manual addition
    # =========================================================================
    set CLK_RST_SIGNALS {
        "pclk"
        "apb_vif.preset_n"
    }

    set INPUT_SIGNALS {
        "apb_vif.psel"
        "apb_vif.penable"
        "apb_vif.pwrite"
        "apb_vif.paddr"
        "apb_vif.pwdata"
    }

    set OUTPUT_SIGNALS {
        "apb_vif.prdata"
        "apb_vif.pready"
        "apb_vif.pslverr"
    }

    # =========================================================================
    # Assertion Definitions
    # NOTE: paths assume the interface is instantiated as "apb_vif" inside
    # "tb_top" (matches: apb_if apb_vif(.pclk(pclk)); in tb_top.sv).
    # If Verdi's assertion browser shows a different hierarchical path,
    # copy it from there instead — these are the label names from apb_if.sv.
    # =========================================================================
    set ASSERTION_SIGNALS {
        "/tb_top/apb_vif/PENABLE_AT_SETUP_PHASE_A"
        "/tb_top/apb_vif/PENABLE_ENTERING_SETUP_PHASE_A"
        "/tb_top/apb_vif/PENABLE_EXITING_SETUP_PHASE_A"
        "/tb_top/apb_vif/PENABLE_STABLE_AT_ACCESS_PHASE_A"
        "/tb_top/apb_vif/PWRITE_STABLE_AT_ACCESS_PHASE_A"
        "/tb_top/apb_vif/PADDR_STABLE_AT_ACCESS_PHASE_A"
        "/tb_top/apb_vif/PWDATA_STABLE_AT_ACCESS_PHASE_A"
        "/tb_top/apb_vif/UNKNOWN_VALUE_PSEL_A"
        "/tb_top/apb_vif/UNKNOWN_VALUE_PENABLE_A"
        "/tb_top/apb_vif/UNKNOWN_VALUE_PWRITE_A"
        "/tb_top/apb_vif/UNKNOWN_VALUE_PADDR_A"
        "/tb_top/apb_vif/UNKNOWN_VALUE_PWDATA_A"
        "/tb_top/apb_vif/UNKNOWN_VALUE_PRDATA_A"
        "/tb_top/apb_vif/UNKNOWN_VALUE_PREADY_A"
        "/tb_top/apb_vif/UNKNOWN_VALUE_PSLVERR_A"
    }

    # =========================================================================
    # Color Palette
    # =========================================================================
    set COLOR_CLK         ID_GREEN6      ;# Clock: green
    set COLOR_RST         ID_RED5        ;# Reset: red
    set COLOR_PSEL        ID_BLUE4       ;# psel: blue
    set COLOR_PENABLE     ID_YELLOW6     ;# penable: yellow
    set COLOR_PWRITE      ID_ORANGE5     ;# pwrite: orange
    set COLOR_PADDR       ID_PURPLE7     ;# paddr: purple
    set COLOR_PWDATA      ID_CYAN6       ;# pwdata: cyan
    set COLOR_PRDATA      ID_GREEN3      ;# prdata: light green
    set COLOR_PREADY      ID_GRAY4       ;# pready: gray
    set COLOR_PSLVERR     ID_RED3        ;# pslverr: light red

    # =========================================================================
    # Helper Procedures
    # =========================================================================
    proc add_signals_to_group { wvWin trWin signals group_name } {
        srcDeselectAll -win $trWin
        foreach sig $signals {
            srcSelect -win $trWin -signal $sig
        }
        srcAddSelectedToWave -clipboard -win $trWin
        wvSetPosition -win $wvWin [list ($group_name 0)]
        wvDrop -win $wvWin
    }

    proc add_assertions_to_group { wvWin signals group_name } {
        wvSetPosition -win $wvWin [list ($group_name 0)]
        foreach sig $signals {
            wvAddSignal -win $wvWin $sig
        }
    }

    proc color_signal { wvWin group_name index color } {
        wvSelectSignal -win $wvWin [list ($group_name $index)]
        wvChangeDisplayAttr -win $wvWin -c $color -lw 2 -ls solid
    }

    # =========================================================================
    # Clear Default Group
    # =========================================================================
    wvSelectGroup -win $wvWin {G1}
    wvCut -win $wvWin

    # =========================================================================
    # Create Wave Groups
    # =========================================================================
    set GROUP_CLK_RST    "CLK_RST"
    set GROUP_INPUT      "INPUT_DATA"
    set GROUP_OUTPUT     "OUTPUT_DATA"
    set GROUP_ASSERT     "ASSERTIONS"

    foreach group [list $GROUP_CLK_RST $GROUP_INPUT $GROUP_OUTPUT $GROUP_ASSERT] {
        wvSetPosition -win $wvWin [list ($group 0)]
        wvAddGroup -win $wvWin $group
    }

    # =========================================================================
    # Populate Groups
    # =========================================================================
    add_signals_to_group    $wvWin $trWin $CLK_RST_SIGNALS   $GROUP_CLK_RST
    add_signals_to_group    $wvWin $trWin $INPUT_SIGNALS     $GROUP_INPUT
    add_signals_to_group    $wvWin $trWin $OUTPUT_SIGNALS    $GROUP_OUTPUT
    add_assertions_to_group $wvWin        $ASSERTION_SIGNALS $GROUP_ASSERT

    # =========================================================================
    # Apply Per-Signal Colors — CLK_RST Group
    # =========================================================================
    color_signal $wvWin $GROUP_CLK_RST 1 $COLOR_CLK      ;# pclk
    color_signal $wvWin $GROUP_CLK_RST 2 $COLOR_RST      ;# preset_n

    # =========================================================================
    # Apply Per-Signal Colors — INPUT_DATA Group
    # =========================================================================
    color_signal $wvWin $GROUP_INPUT 1 $COLOR_PSEL       ;# psel
    color_signal $wvWin $GROUP_INPUT 2 $COLOR_PENABLE    ;# penable
    color_signal $wvWin $GROUP_INPUT 3 $COLOR_PWRITE     ;# pwrite
    color_signal $wvWin $GROUP_INPUT 4 $COLOR_PADDR      ;# paddr
    color_signal $wvWin $GROUP_INPUT 5 $COLOR_PWDATA     ;# pwdata

    # =========================================================================
    # Apply Per-Signal Colors — OUTPUT_DATA Group
    # =========================================================================
    color_signal $wvWin $GROUP_OUTPUT 1 $COLOR_PRDATA    ;# prdata
    color_signal $wvWin $GROUP_OUTPUT 2 $COLOR_PREADY    ;# pready
    color_signal $wvWin $GROUP_OUTPUT 3 $COLOR_PSLVERR   ;# pslverr

    # =========================================================================
    # ASSERTIONS — Default Tool Colors (No Override)
    # =========================================================================
    # Verdi automatically assigns distinct colors to assertions.
    # No manual color assignment here.

    # =========================================================================
    # Final Layout
    # =========================================================================
    wvSetCursor -win $wvWin -visible on
    wvSetSpacing -win $wvWin 10
    wvChangeDisplayAttr -win $wvWin -h 10
    wvSelectAll -win $wvWin
    wvFitSelected -win $wvWin

    # =========================================================================
    # Save Session
    # =========================================================================
    wvSaveSignal -win $wvWin "AutoSaveSignal.rc"
    wvZoomFull -win $wvWin

    puts "Waveform configuration complete:"
    puts "  - $GROUP_CLK_RST:    [llength $CLK_RST_SIGNALS] signals (green/red)"
    puts "  - $GROUP_INPUT:      [llength $INPUT_SIGNALS] signals (multi-color)"
    puts "  - $GROUP_OUTPUT:     [llength $OUTPUT_SIGNALS] signals (multi-color)"
    puts "  - $GROUP_ASSERT:     [llength $ASSERTION_SIGNALS] assertions (default)"
}
