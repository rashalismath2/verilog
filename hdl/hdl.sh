#!/bin/bash

# Required tools:
# brew install icarus-verilog yosys surfer graphviz xdot
#
# Install this CLI globally:
# chmod +x hdl.sh
# mkdir -p ~/.local/bin
# cp hdl.sh ~/.local/bin/hdl
# export PATH="$HOME/.local/bin:$PATH"
# source ~/.zshrc
#
# Example:
# hdl project create my_project
# cd my_project
# hdl module create and_gate
# cd modules/and_gate
# hdl run
# hdl wave
# hdl synth
# hdl png
# hdl fsm

set -e

COMMAND=$1
ACTION=$2
NAME=$3

PROJECT_MARKER=".hdlproject"

find_project_root() {
    local dir="$PWD"

    while [ "$dir" != "/" ]; do
        if [ -f "$dir/$PROJECT_MARKER" ]; then
            echo "$dir"
            return 0
        fi

        dir=$(dirname "$dir")
    done

    return 1
}

require_project() {
    PROJECT_ROOT=$(find_project_root) || {
        echo "Not inside an HDL project."
        echo "Create one with:"
        echo "  hdl project create <project_name>"
        exit 1
    }
}

get_current_module() {
    require_project

    local relative_path="${PWD#"$PROJECT_ROOT"/}"

    if [ "$PWD" = "$PROJECT_ROOT" ]; then
        echo "This command must be run from inside a module directory."
        echo "Example:"
        echo "  cd modules/and_gate"
        exit 1
    fi

    case "$relative_path" in
        modules/*)
            MODULE=$(echo "$relative_path" | cut -d/ -f2)
            MODULE_DIR="$PROJECT_ROOT/modules/$MODULE"
            ;;
        *)
            echo "This command must be run from inside a module directory under:"
            echo "  $PROJECT_ROOT/modules"
            exit 1
            ;;
    esac

    if [ ! -f "$MODULE_DIR/$MODULE.v" ]; then
        echo "Module source not found:"
        echo "  $MODULE_DIR/$MODULE.v"
        exit 1
    fi
}

get_all_source_files() {
    require_project
    find "$PROJECT_ROOT/modules" -type f -name '*.v' ! -name '*_tb.v' | sort
}

create_project() {
    if [ -z "$NAME" ]; then
        echo "Usage:"
        echo "  hdl project create <project_name>"
        exit 1
    fi

    if [ -e "$NAME" ]; then
        echo "A file or directory named '$NAME' already exists."
        exit 1
    fi

    mkdir -p "$NAME/modules"

    cat > "$NAME/$PROJECT_MARKER" <<EOF_PROJECT
name=$NAME
EOF_PROJECT

    echo ""
    echo "Created HDL project: $NAME"
    echo "Project directory:"
    echo "  $PWD/$NAME"
    echo ""
    echo "Next:"
    echo "  cd \"$NAME\""
    echo "  hdl module create and_gate"
    echo ""
}

create_module() {
    if [ -z "$NAME" ]; then
        echo "Usage:"
        echo "  hdl module create <name>"
        exit 1
    fi

    require_project

    local module_dir="$PROJECT_ROOT/modules/$NAME"

    if [ -e "$module_dir" ]; then
        echo "Module '$NAME' already exists:"
        echo "  $module_dir"
        exit 1
    fi

    mkdir -p "$module_dir"

    cat > "$module_dir/$NAME.v" <<EOF_MODULE
module $NAME(
    input a,
    input b,
    output y
);

assign y = a & b;

endmodule
EOF_MODULE

    cat > "$module_dir/${NAME}_tb.v" <<EOF_TB
\`timescale 1ns/1ps

module ${NAME}_tb;

reg a;
reg b;
wire y;

$NAME uut (
    .a(a),
    .b(b),
    .y(y)
);

initial begin
    \$dumpfile("wave.vcd");
    \$dumpvars(0, ${NAME}_tb);

    a = 0;
    b = 0;
    #10;

    a = 0;
    b = 1;
    #10;

    a = 1;
    b = 0;
    #10;

    a = 1;
    b = 1;
    #10;

    \$finish;
end

endmodule
EOF_TB

    echo ""
    echo "Created module: $NAME"
    echo "Directory:"
    echo "  $module_dir"
    echo ""
    echo "Files:"
    echo "  $NAME.v"
    echo "  ${NAME}_tb.v"
    echo ""
    echo "Next:"
    echo "  cd \"$module_dir\""
    echo ""
}

run_simulation() {
    get_current_module

    cd "$MODULE_DIR"

    echo ""
    echo "Compiling $MODULE..."
    echo ""

    local source_files=()
    while IFS= read -r file; do
        source_files+=("$file")
    done < <(get_all_source_files)

    iverilog -o simulation "${source_files[@]}" "${MODULE}_tb.v"

    echo ""
    echo "Running simulation..."
    echo ""

    vvp simulation
}

waveform() {
    get_current_module

    cd "$MODULE_DIR"

    if [ ! -f "wave.vcd" ]; then
        echo "wave.vcd not found."
        echo ""
        echo "Run:"
        echo "  hdl run"
        echo ""
        exit 1
    fi

    surfer wave.vcd
}

synthesis() {
    get_current_module

    cd "$MODULE_DIR"

    local source_files=()
    while IFS= read -r file; do
        source_files+=("$file")
    done < <(get_all_source_files)

    local yosys_sources=""
    for file in "${source_files[@]}"; do
        yosys_sources+="read_verilog \"$file\"; "
    done

    yosys -p "
        $yosys_sources
        prep -top $MODULE;
        select -module $MODULE;
        show -format dot -prefix $MODULE
    "
}

png() {
    get_current_module

    cd "$MODULE_DIR"

    local source_files=()
    while IFS= read -r file; do
        source_files+=("$file")
    done < <(get_all_source_files)

    local yosys_sources=""
    for file in "${source_files[@]}"; do
        yosys_sources+="read_verilog \"$file\"; "
    done

    yosys -p "
        $yosys_sources
        prep -top $MODULE;
        select -module $MODULE;
        show -format dot -prefix $MODULE
    "

    dot \
        -Tpng \
        "$MODULE.dot" \
        -o "$MODULE.png"

    echo ""
    echo "Created:"
    echo "  $MODULE.png"
    echo ""

    open "$MODULE.png"
}

fsm() {
    get_current_module

    cd "$MODULE_DIR"

    local source_files=()
    while IFS= read -r file; do
        source_files+=("$file")
    done < <(get_all_source_files)

    local yosys_sources=""
    for file in "${source_files[@]}"; do
        yosys_sources+="read_verilog \"$file\"; "
    done

    local kiss_file="${MODULE}_fsm.kiss2"
    local dot_file="${MODULE}_fsm.dot"
    local png_file="${MODULE}_fsm.png"

    rm -f "$kiss_file" "$dot_file" "$png_file"

    echo ""
    echo "Extracting FSM from $MODULE..."
    echo ""

    yosys -p "
        $yosys_sources
        hierarchy -check -top $MODULE;
        proc;
        opt;
        fsm_detect;
        fsm_extract;
        fsm_export -o $kiss_file;
    "

    if [ ! -s "$kiss_file" ]; then
        echo ""
        echo "No FSM was exported."
        echo ""
        echo "Make sure the module contains a state register that Yosys can detect as an FSM."
        exit 1
    fi

    awk '
        BEGIN {
            print "digraph FSM {"
            print "  rankdir=LR;"
            print "  node [shape=circle];"
            print "  __start [shape=point];"

            input_count = -1
            output_count = -1
        }

        /^\.i / {
            input_count = $2
            next
        }

        /^\.o / {
            output_count = $2
            next
        }

        /^\.r / {
            reset_state = $2
            next
        }

        /^\./ {
            next
        }

        NF > 0 {
            input = ""
            output = ""

            if (input_count == 0) {
                current = $1
                next_state = $2

                if (output_count > 0 && NF >= 3) {
                    output = $3
                }
            }
            else {
                input = $1
                current = $2
                next_state = $3

                if (output_count > 0 && NF >= 4) {
                    output = $4
                }
            }

            if (current == "" || next_state == "") {
                next
            }

            states[current] = 1
            states[next_state] = 1

            label = ""

            if (input != "" && input != "-") {
                label = "in=" input
            }

            if (output != "" && output != "-") {
                if (label != "") {
                    label = label " / "
                }

                label = label "out=" output
            }

            if (label != "") {
                transitions[++count] = "  \"" current "\" -> \"" next_state "\" [label=\"" label "\"];"
            }
            else {
                transitions[++count] = "  \"" current "\" -> \"" next_state "\";"
            }
        }

        END {
            for (state in states) {
                print "  \"" state "\";"
            }

            if (reset_state != "") {
                print "  __start -> \"" reset_state "\";"
            }

            for (i = 1; i <= count; i++) {
                print transitions[i]
            }

            print "}"
        }
    ' "$kiss_file" > "$dot_file"

    dot -Tpng "$dot_file" -o "$png_file"

    echo ""
    echo "Created:"
    echo "  $kiss_file"
    echo "  $dot_file"
    echo "  $png_file"
    echo ""

    open "$png_file"
}

all() {
    run_simulation
    png
}

show_project_info() {
    require_project

    echo ""
    echo "HDL Project"
    echo "-----------"
    echo "Root:"
    echo "  $PROJECT_ROOT"
    echo ""

    if [ -f "$PROJECT_ROOT/$PROJECT_MARKER" ]; then
        cat "$PROJECT_ROOT/$PROJECT_MARKER"
    fi

    echo ""
}

list_modules() {
    require_project

    echo ""
    echo "Modules"
    echo "-------"

    if [ ! -d "$PROJECT_ROOT/modules" ]; then
        echo "No modules directory found."
        return
    fi

    found=false

    for module_dir in "$PROJECT_ROOT/modules"/*; do
        if [ -d "$module_dir" ]; then
            basename "$module_dir"
            found=true
        fi
    done

    if [ "$found" = false ]; then
        echo "No modules found."
    fi

    echo ""
}

clean_module() {
    get_current_module

    cd "$MODULE_DIR"

    echo "Cleaning generated files..."

    rm -f simulation
    rm -f wave.vcd
    rm -f "$MODULE.dot"
    rm -f "$MODULE.png"
    rm -f "${MODULE}_fsm.kiss2"
    rm -f "${MODULE}_fsm.dot"
    rm -f "${MODULE}_fsm.png"

    echo "Done."
}

show_help() {
    echo ""
    echo "HDL CLI"
    echo "======="
    echo ""
    echo "Project commands:"
    echo ""
    echo "  hdl project create <name>"
    echo "      Create a new HDL project."
    echo ""
    echo "  hdl project info"
    echo "      Show the current project root."
    echo ""
    echo "Module commands:"
    echo ""
    echo "  hdl module create <name>"
    echo "      Create a module inside the current project."
    echo ""
    echo "  hdl module list"
    echo "      List modules in the current project."
    echo ""
    echo "Commands to run inside a module:"
    echo ""
    echo "  hdl run"
    echo "      Compile and run the testbench."
    echo ""
    echo "  hdl wave"
    echo "      Open wave.vcd in Surfer."
    echo ""
    echo "  hdl synth"
    echo "      Run Yosys and display the synthesized circuit."
    echo ""
    echo "  hdl png"
    echo "      Generate and open a PNG of the synthesized circuit."
    echo ""
    echo "  hdl fsm"
    echo "      Extract the module FSM with Yosys and open a Graphviz state diagram."
    echo ""
    echo "  hdl all"
    echo "      Run simulation and generate synthesis PNG."
    echo ""
    echo "  hdl clean"
    echo "      Remove generated simulation/synthesis files."
    echo ""
}

case "$COMMAND" in

    project)
        case "$ACTION" in

            create)
                create_project
                ;;

            info)
                show_project_info
                ;;

            *)
                echo "Usage:"
                echo "  hdl project create <project_name>"
                echo "  hdl project info"
                ;;

        esac
        ;;

    module)
        case "$ACTION" in

            create)
                create_module
                ;;

            list)
                list_modules
                ;;

            *)
                echo "Usage:"
                echo "  hdl module create <name>"
                echo "  hdl module list"
                ;;

        esac
        ;;

    run)
        run_simulation
        ;;

    wave)
        waveform
        ;;

    synth)
        synthesis
        ;;

    png)
        png
        ;;

    fsm)
        fsm
        ;;

    all)
        all
        ;;

    clean)
        clean_module
        ;;

    help)
        show_help
        ;;

    --help)
        show_help
        ;;

    -h)
        show_help
        ;;

    *)
        show_help
        ;;

esac
