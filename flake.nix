{
    inputs = { } ;
    outputs =
        { self } :
            {
                lib =
                    { input ? x : x , output ? x : x } :
                        output
                            (
                                let
                                    base =
                                        { pkgs , config , ... } @module :
                                            let
                                                identified = input module ;
                                                in
                                                    with identified ;
                                                        {
                                                            config =
                                                                {
                                                                    sequential =
                                                                        {
                                                                            outputs =
                                                                                {
                                                                                    execute =
                                                                                        pkgs.writeShellApplication
                                                                                            {
                                                                                                name = "sequential" ;
                                                                                                runtimeEnv =
                                                                                                    {
                                                                                                        CEILING = builtins.toString config.sequential.configuration.ceiling ;
                                                                                                        DIGITS = "%0${ builtins.toString ( builtins.stringLength ( builtins.toString ( config.sequential.configuration.ceiling - 1 ) ) ) }d" ;
                                                                                                        COUNTER = "${ config.sequential.configuration.directory }/counter" ;
                                                                                                        DIRECTORY = config.sequential.configuration.directory ;
                                                                                                        GROUP = config.sequential.configuration.group ;
                                                                                                        LOCK = "${ config.sequential.configuration.directory }/lock" ;
                                                                                                    } ;
                                                                                                runtimeInputs = [ pkgs.coreutils pkgs.util-linux ] ;
                                                                                                text =
                                                                                                    ''
                                                                                                        readonly CEILING DIGITS COUNTER DIRECTORY GROUP LOCK
                                                                                                        if [[ ! -d "$DIRECTORY" ]]
                                                                                                        then
                                                                                                            echo "ERROR:  sequential has not been initialized.  $DIRECTORY does not exist"
                                                                                                            exit 9
                                                                                                        else
                                                                                                            if ! touch "$LOCK" > /dev/null 2>&1
                                                                                                            then
                                                                                                                echo "ERROR:  sequential has not been initialized.  $LOCK is untouchable" >&2
                                                                                                                exit 9
                                                                                                            fi
                                                                                                            if ! touch "$COUNTER" > /dev/null 2>&1
                                                                                                            then
                                                                                                                echo "ERROR:  sequential has not been initialized. $COUNTER is untouchable" >&2
                                                                                                                exit 9
                                                                                                            fi
                                                                                                            exec {CHANNEL}>> "$LOCK"
                                                                                                            flock -x "$CHANNEL"
                                                                                                            readonly CHANNEL
                                                                                                            CURRENT="$( cat "$COUNTER" )"
                                                                                                            readonly CURRENT
                                                                                                            [[ "$CURRENT" =~ ^[0-9]+$ ]] || exit 1
                                                                                                            readonly NEXT=$(( ( CURRENT + 1 ) % CEILING ))
                                                                                                            echo -n "$NEXT" > "$COUNTER"
                                                                                                            # shellcheck disable=SC2059
                                                                                                            printf "$DIGITS" "$CURRENT"
                                                                                                        fi
                                                                                                    '' ;
                                                                                            } ;
                                                                                    setup =
                                                                                        pkgs.writeShellApplication
                                                                                            {
                                                                                                name = "sequential" ;
                                                                                                runtimeEnv =
                                                                                                    {
                                                                                                        COUNTER = "${ config.sequential.configuration.directory }/counter" ;
                                                                                                        DIRECTORY = config.sequential.configuration.directory ;
                                                                                                        GROUP = config.sequential.configuration.group ;
                                                                                                        LOCK = "${ config.sequential.configuration.directory }/lock" ;
                                                                                                        START = lib.fixedWidthString ( builtins.stringLength ( builtins.toString config.sequential.configuration.ceiling ) ) "0" "0" ;
                                                                                                    } ;
                                                                                                runtimeInputs = [ pkgs.coreutils pkgs.util-linux ] ;
                                                                                                text =
                                                                                                    ''
                                                                                                        readonly COUNTER DIRECTORY GROUP LOCK
                                                                                                        mkdir --parents "$DIRECTORY"
                                                                                                        touch "$LOCK"
                                                                                                        chown "root:$GROUP" "$LOCK"
                                                                                                        chmod 0660 "$LOCK"
                                                                                                        exec {CHANNEL}>> "$LOCK"
                                                                                                        flock -x "$CHANNEL"
                                                                                                        readonly CHANNEL
                                                                                                        chown "root:$GROUP" "$DIRECTORY"
                                                                                                        chmod 0750 "$DIRECTORY"
                                                                                                        if [[ ! -f "$COUNTER" ]]
                                                                                                        then
                                                                                                            echo "$START" > "$COUNTER"
                                                                                                        fi
                                                                                                        touch "$COUNTER"
                                                                                                        chown "root:$GROUP" "$COUNTER"
                                                                                                        chmod 0660 "$COUNTER"
                                                                                                    '' ;
                                                                                            } ;
                                                                                } ;
                                                                        } ;
                                                                } ;
                                                            options.sequential =
                                                                {
                                                                    configuration =
                                                                        {
                                                                            ceiling = lib.mkOption { default = 10000000000000000 ; type = lib.types.ints.positive ; } ;
                                                                            directory = lib.mkOption { default = "/etc/sequential" ; type = lib.types.strMatching "/.*" ; } ;
                                                                            group = lib.mkOption { default = "sequential" ; type = lib.types.strMatching "[a-z_][a-z0-9_-]*" ; } ;
                                                                        } ;
                                                                    outputs =
                                                                        {
                                                                            execute = lib.mkOption { readOnly = true ; type = lib.types.package ; } ;
                                                                            setup = lib.mkOption { readOnly = true ; type = lib.types.package ; } ;
                                                                        } ;
                                                                } ;
                                                        } ;
                                    check =
                                        { lib , pkgs , config , ... } @module :
                                            {
                                                config.sequential.outputs.check =
                                                    { sequential } :
                                                        pkgs.testers.runNixOSTest
                                                            {
                                                                name = "check" ;
                                                                nodes.local =
                                                                    { config , ... } :
                                                                        {
                                                                            config =
                                                                                {
                                                                                    environment.systemPackages =
                                                                                        [
                                                                                            (
                                                                                                pkgs.writeShellApplication
                                                                                                    {
                                                                                                        name = "execute" ;
                                                                                                        runtimeEnv =
                                                                                                            {
                                                                                                                CHECK_DIRECTORY = "/build/7155994121146513/sequential" ;
                                                                                                                STANDARD_OUTPUT_FILE = builtins.toFile "standard-output" sequential ;
                                                                                                            } ;
                                                                                                        runtimeInputs =
                                                                                                            [
                                                                                                                config.sequential.outputs.execute
                                                                                                                pkgs.coreutils
                                                                                                                pkgs.diffutils
                                                                                                            ] ;
                                                                                                        text =
                                                                                                            ''
                                                                                                                readonly CHECK_DIRECTORY STANDARD_OUTPUT_FILE
                                                                                                                mkdir --parents "$CHECK_DIRECTORY/expected"
                                                                                                                touch "$CHECK_DIRECTORY/expected/standard-error"
                                                                                                                cat "$STANDARD_OUTPUT_FILE" > "$CHECK_DIRECTORY/expected/standard-output"
                                                                                                                echo "0" > "$CHECK_DIRECTORY/expected/status"
                                                                                                                mkdir --parents "$CHECK_DIRECTORY/observed"
                                                                                                                if sequential > "$CHECK_DIRECTORY/observed/standard-output" 2> "$CHECK_DIRECTORY/observed/standard-error"
                                                                                                                then
                                                                                                                    echo "$?" > "$CHECK_DIRECTORY/observed/status"
                                                                                                                else
                                                                                                                    echo "$?" > "$CHECK_DIRECTORY/observed/status"
                                                                                                                fi
                                                                                                                diff --recursive --unified "$CHECK_DIRECTORY/expected" "$CHECK_DIRECTORY/observed"
                                                                                                            '' ;
                                                                                                    }
                                                                                            )
                                                                                            (
                                                                                                pkgs.writeShellApplication
                                                                                                    {
                                                                                                        name = "setup" ;
                                                                                                        runtimeEnv =
                                                                                                            {
                                                                                                                CHECK_DIRECTORY = "/build/7155994121146513/sequential" ;
                                                                                                                GROUP = config.sequential.configuration.group ;
                                                                                                                STANDARD_OUTPUT_FILE = builtins.toFile "standard-output" sequential ;
                                                                                                            } ;
                                                                                                        runtimeInputs = [ config.sequential.outputs.setup pkgs.coreutils ] ;
                                                                                                        text =
                                                                                                            ''
                                                                                                                readonly CHECK_DIRECTORY STANDARD_OUTPUT_FILE
                                                                                                                sequential
                                                                                                                mkdir --parents "$CHECK_DIRECTORY/expected"
                                                                                                                chgrp --recursive "$GROUP" "$CHECK_DIRECTORY"
                                                                                                                chmod --recursive g+rwX "$CHECK_DIRECTORY"
                                                                                                            '' ;
                                                                                                    }
                                                                                            )
                                                                                        ] ;
                                                                                    sequential.configuration =
                                                                                        {
                                                                                            ceiling = 6259622432973217 ;
                                                                                            directory = "/build/6976519157923242/sequential" ;
                                                                                            group = "sequential-group" ;
                                                                                        } ;
                                                                                    users =
                                                                                        {
                                                                                            groups.sequential-group = { } ;
                                                                                            users.user = { extraGroups = [ "sequential-group" ] ; isNormalUser = true ; } ;
                                                                                        } ;
                                                                                } ;
                                                                            imports = [ base ] ;
                                                                        } ;
                                                                testScript =
                                                                    ''
                                                                        local.wait_for_unit("multi-user.target")
                                                                        local.succeed("setup")
                                                                        local.succeed("su --shell /bin/sh user --command execute")
                                                                    '' ;
                                                            } ;
                                                options.sequential.outputs.check =
                                                    lib.mkOption
                                                        {
                                                            readOnly = true ;
                                                            type = lib.types.functionTo lib.types.package ;
                                                        } ;
                                            } ;
                                checks =
                                    { lib , pkgs , config , ... } @module :
                                        {
                                            config.sequential =
                                                {
                                                    checks =
                                                        [
                                                            {
                                                                check =
                                                                    let
                                                                        eval =
                                                                            lib.evalModules
                                                                                {
                                                                                    specialArgs = { inherit pkgs ; } ;
                                                                                    modules =
                                                                                        [
                                                                                            (
                                                                                                { ... } :
                                                                                                    {
                                                                                                        config.sequential.configuration =
                                                                                                            {
                                                                                                                ceiling = 6956881956296652 ;
                                                                                                                directory = "/build/2265398274295692/sequential" ;
                                                                                                                group = "6221816246648229" ;
                                                                                                            } ;
                                                                                                    }
                                                                                            )
                                                                                            base
                                                                                            check
                                                                                        ] ;
                                                                                } ;
                                                                        in eval.config.sequential.outputs.check { sequential = "0000000000000000" ; } ;
                                                                description = "easy" ;
                                                                enable = true ;
                                                            }
                                                        ] ;
                                                } ;
                                            imports = [ base check ] ;
                                            options.sequential =
                                                {
                                                    checks =
                                                        lib.mkOption
                                                            {
                                                                type =
                                                                    let
                                                                        type =
                                                                            lib.types.submodule
                                                                                {
                                                                                    options =
                                                                                        {
                                                                                            check = lib.mkOption { type = lib.types.package ; } ;
                                                                                            description = lib.mkOption { type = lib.types.str ; } ;
                                                                                            enable = lib.mkOption { type = lib.types.bool ; } ;
                                                                                        } ;
                                                                                } ;
                                                                            in lib.types.listOf type ;
                                                            } ;
                                                } ;
                                        } ;
                                in
                                    { pkgs , config , ... } @module :
                                        {
                                            imports = [ base check checks ] ;
                                            key = "5967424739835471" ;
                                        }
                            ) ;
            } ;
}