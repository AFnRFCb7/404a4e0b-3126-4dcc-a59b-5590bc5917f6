
{
    inputs = { failure.url = "github:AFnRFCb7/7d56a962-7ec8-4735-aa54-1493714c9d1c/main" ; } ;
    outputs =
        { failure , self } :
            {
                lib =
                    let
                        check =
                            { lib , pkgs , config , ... } @module :
                                {
                                    config.check.output =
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
                                                                                                COUNTER = "${ internal.implementation.directory }/counter" ;
                                                                                                STANDARD_OUTPUT_FILE = builtins.toFile "standard-output" internal.check.sequential ;
                                                                                                START = if internal.check.start == null then "" else internal.check.start ;
                                                                                            } ;
                                                                                        runtimeInputs =
                                                                                            [
                                                                                                config.outputs.execute
                                                                                                pkgs.coreutils
                                                                                                pkgs.diffutils
                                                                                            ] ;
                                                                                        text =
                                                                                            ''
                                                                                                readonly CHECK_DIRECTORY COUNTER STANDARD_OUTPUT_FILE START
                                                                                                mkdir --parents "$CHECK_DIRECTORY/expected"
                                                                                                touch "$CHECK_DIRECTORY/expected/standard-error"
                                                                                                cat "$STANDARD_OUTPUT_FILE" > "$CHECK_DIRECTORY/expected/standard-output"
                                                                                                echo "0" > "$CHECK_DIRECTORY/expected/status"
                                                                                                mkdir --parents "$CHECK_DIRECTORY/observed"
                                                                                                if [[ -n "$START" ]]
                                                                                                then
                                                                                                    echo -e "$START" > "$COUNTER"
                                                                                                fi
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
                                                                                                GROUP = internal.implementation.group ;
                                                                                            } ;
                                                                                        runtimeInputs = [ config.outputs.setup pkgs.coreutils ] ;
                                                                                        text =
                                                                                            ''
                                                                                                readonly CHECK_DIRECTORY
                                                                                                sequential
                                                                                                mkdir --parents "$CHECK_DIRECTORY/expected"
                                                                                                chgrp --recursive "$GROUP" "$CHECK_DIRECTORY"
                                                                                                chmod --recursive g+rwX "$CHECK_DIRECTORY"
                                                                                            '' ;
                                                                                    }
                                                                            )
                                                                        ] ;
                                                                    configuration = internal.implementation ;
                                                                    users =
                                                                        {
                                                                            groups.${ internal.implementation.group } = { } ;
                                                                            users.user = { extraGroups = [ internal.implementation.group ] ; isNormalUser = true ; } ;
                                                                        } ;
                                                                } ;
                                                            imports = [ implementation ] ;
                                                        } ;
                                            testScript =
                                                ''
                                                    local.wait_for_unit("multi-user.target")
                                                    local.succeed("setup")
                                                    local.succeed("su --shell /bin/sh user --command execute")
                                                '' ;
                                        } ;
                                    key = "8998684158796137" ;
                                    options.check =
                                        {
                                            configuration =
                                                {
                                                    sequential = lib.mkOption { default = "0000000000000001" ; type = lib.types.str ; } ;
                                                    start = lib.mkOption { default = null ; type = lib.types.nullOr lib.types.str ; } ;
                                                } ;
                                            output =
                                                lib.mkOption
                                                    {
                                                        readOnly = true ;
                                                        type = lib.types.package ;
                                                    } ;
                                        } ;
                                } ;
                        checks =
                            { lib , pkgs , config , ... } :
                                {
                                    config.checks =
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
                                                                            implementation
                                                                            check
                                                                        ] ;
                                                                } ;
                                                        in eval.config.check.output ;
                                                description = "the defaults work" ;
                                                enable = true ;
                                            }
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
                                                                                    check.configuration =
                                                                                        {
                                                                                            sequential = "0000" ;
                                                                                            start = "9999" ;
                                                                                        } ;
                                                                                    configuration =
                                                                                        {
                                                                                            ceiling = 10000 ;
                                                                                            directory = "/build/4654162484754277/check" ;
                                                                                            group = "g3684982567869237" ;
                                                                                        } ;
                                                                                }
                                                                            )
                                                                            implementation
                                                                            check
                                                                        ] ;
                                                                } ;
                                                        in eval.config.check.output ;
                                                description = "rollover with overriden configuration" ;
                                                enable = true ;
                                            }
                                        ] ;
                                    imports = [ implementation check ] ;
                                    key = "7969737463337995" ;
                                    options.checks =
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
                        implementation =
                            { config , lib , options , pkgs , ... } @module :
                                {
                                    config =
                                        {
                                            internal =
                                                configuration :
                                                    {
                                                        execute =
                                                            pkgs.writeShellApplication
                                                                {
                                                                    name = "sequential" ;
                                                                    passthru.directory = config.internal.directory ;
                                                                    runtimeEnv =
                                                                        {
                                                                            CEILING = builtins.toString config.configuration.ceiling ;
                                                                            DIGITS = "%0${ builtins.toString ( builtins.stringLength ( builtins.toString ( config.configuration.ceiling - 1 ) ) ) }d" ;
                                                                            COUNTER = "${ config.configuration.directory }/counter" ;
                                                                            DIRECTORY = config.configuration.directory ;
                                                                            GROUP = config.configuration.group ;
                                                                            LOCK = "${ config.configuration.directory }/lock" ;
                                                                            SEQUENTIAL = if configuration == null then "" else configuration.sequential ;
                                                                        } ;
                                                                    runtimeInputs = [ pkgs.coreutils pkgs.util-linux config.internal.packages.failure ] ;
                                                                    text =
                                                                        ''
                                                                            readonly CEILING DIGITS COUNTER DIRECTORY GROUP LOCK
                                                                            if [[ ! -d "$DIRECTORY" ]]
                                                                            then
                                                                                failure 5155218379356829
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
                                                                                if [[ -n "$SEQUENTIAL" ]] && [[ "$NEXT" != "$SEQUENTIAL" ]]
                                                                                then
                                                                                    failure 5615312611356484 "$CEILING" "$CURRENT" "$DIGITS" "$NEXT" "$SEQUENTIAL"
                                                                                fi
                                                                                echo -n "$NEXT" > "$COUNTER"
                                                                                # shellcheck disable=SC2059
                                                                                printf "$DIGITS" "$NEXT"
                                                                            fi
                                                                        '' ;
                                                                } ;
                                                        setup =
                                                            pkgs.writeShellApplication
                                                                {
                                                                    name = "sequential" ;
                                                                    runtimeEnv =
                                                                        {
                                                                            COUNTER = "${ config.configuration.directory }/counter" ;
                                                                            DIGITS = "%0${ builtins.toString ( builtins.stringLength ( builtins.toString ( config.configuration.ceiling - 1 ) ) ) }d" ;
                                                                            DIRECTORY = config.configuration.directory ;
                                                                            GROUP = config.configuration.group ;
                                                                            LOCK = "${ config.configuration.directory }/lock" ;
                                                                            START = if configuration == null then "" else configuration.start ;
                                                                        } ;
                                                                    runtimeInputs = [ pkgs.coreutils pkgs.util-linux ] ;
                                                                    text =
                                                                        ''
                                                                            readonly COUNTER DIGITS DIRECTORY GROUP LOCK
                                                                            mkdir --parents "$DIRECTORY"
                                                                            touch "$LOCK"
                                                                            chown "root:$GROUP" "$LOCK"
                                                                            if [[ ! -f "$COUNTER" ]]
                                                                            then
                                                                                # shellcheck disable=SC2059
                                                                                printf "$DIGITS" 0 > "$COUNTER"
                                                                            fi
                                                                            chown "root:$GROUP" "$COUNTER"
                                                                            chmod 0660 "$COUNTER"
                                                                            if [[ -n "$START" ]]
                                                                            then
                                                                                echo -n "$START" > "$COUNTER"
                                                                            fi
                                                                        '' ;
                                                                } ;
                                                    } ;
                                            outputs = builtins.mapAttrs ( name : value : value null ) config.internal ;
                                        } ;
                                    key = "1395962243989339" ;
                                    options =
                                        {
                                            configuration =
                                                {
                                                    ceiling = lib.mkOption { default = 10000000000000000 ; type = lib.types.ints.positive ; } ;
                                                    directory = lib.mkOption { default = "/etc/sequential" ; type = lib.types.strMatching "/.*" ; } ;
                                                    group = lib.mkOption { default = "sequential" ; type = lib.types.strMatching "[a-z_][a-z0-9_-]*" ; } ;
                                                    packages.failure = lib.mkOption { default = failure.implementation ; type = lib.types.package ; } ;
                                                } ;
                                            internal = builtins.mapAttrs ( name : option : ( builtins.removeAttrs option [ "default" ] ) // { readOnly = true ; type = lib.types.functionTo option.type ; } ) options.outputs ;
                                            outputs =
                                                {
                                                    execute = lib.mkOption { readOnly = true ; type = lib.types.package ; } ;
                                                    setup = lib.mkOption { readOnly = true ; type = lib.types.package ; } ;
                                                } ;
                                        } ;
                                } ;
                        in
                            {
                                check = check ;
                                checks = checks ;
                                implementation = implementation ;
                            } ;
            } ;
}
