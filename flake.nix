
{
    inputs = { failure.url = "github:AFnRFCb7/7d56a962-7ec8-4735-aa54-1493714c9d1c/main" ; } ;
    outputs =
        { failure , self } :
            {
                lib =
                    let
                        check =
                            { lib , pkgs , config , ... }  :
                                {
                                    config.output =
                                        pkgs.testers.runNixOSTest
                                            {
                                                name = "check" ;
                                                nodes.local =
                                                    { ... } :
                                                        {
                                                            config =
                                                                let
                                                                    directory = "/build/sequential/check/${ producer }" ;
                                                                    eval =
                                                                        lib.evalModules
                                                                            {
                                                                                specialArgs = { inherit pkgs ; } ;
                                                                                modules =
                                                                                    [
                                                                                        checker
                                                                                        (
                                                                                            { ... } :
                                                                                                {
                                                                                                    config.inputs =
                                                                                                        {
                                                                                                            check =
                                                                                                                {
                                                                                                                    inherit directory ;
                                                                                                                    invocations =
                                                                                                                        if config.inputs.check == null then [ ]
                                                                                                                        else if builtins.typeOf config.inputs.check == "list" then
                                                                                                                            let
                                                                                                                                generator =
                                                                                                                                    index :
                                                                                                                                        {
                                                                                                                                            arguments = [ ( builtins.toString index ) ] ;
                                                                                                                                            standard-error = "" ;
                                                                                                                                            standard-output = builtins.elemAt config.inputs.check index ;
                                                                                                                                            status = 0 ;
                                                                                                                                        } ;
                                                                                                                                in builtins.genList generator ( builtins.length config.inputs.check )
                                                                                                                        else
                                                                                                                            [
                                                                                                                                {
                                                                                                                                    arguments = config.inputs.check.arguments ;
                                                                                                                                    standard-error = config.inputs.check.standard-error ;
                                                                                                                                    standard-output = null ;
                                                                                                                                    status = 149 ;
                                                                                                                                }
                                                                                                                            ] ;
                                                                                                                } ;
                                                                                                            whitelist =
                                                                                                                if builtins.typeOf config.inputs.check == "set" then
                                                                                                                    builtins.map ( value : { inherit ( value ) arguments standard-error ; standard-input = null ; } ) config.inputs.check.whitelist
                                                                                                                else [ ] ;
                                                                                                        } ;
                                                                                                }
                                                                                        )
                                                                                    ] ;
                                                                            } ;
                                                                    in
                                                                        {
                                                                            environment.systemPackages =
                                                                                [
                                                                                    (
                                                                                        pkgs.writeShellApplication
                                                                                            {
                                                                                                name = "setup" ;
                                                                                                runtimeEnv = { DIRECTORY = directory ; } ;
                                                                                                runtimeInputs =
                                                                                                    [
                                                                                                        (
                                                                                                            pkgs.writeShellApplication
                                                                                                                {
                                                                                                                    name = "setup" ;
                                                                                                                    runtimeEnv =
                                                                                                                        {
                                                                                                                            SEQUENTIAL_DIRECTORY = eval.config.output.directory ;
                                                                                                                            SEQUENTIAL_GROUP = eval.config.output.group ;
                                                                                                                        } ;
                                                                                                                    runtimeInputs = [ pkgs.coreutils ] ;
                                                                                                                    text = config.inputs.setup ;
                                                                                                                }
                                                                                                        )
                                                                                                    ] ;
                                                                                                text =
                                                                                                    ''
                                                                                                        readonly DIRECTORY
                                                                                                        mkdir --parents "$DIRECTORY"
                                                                                                        chmod 0777 "$DIRECTORY"
                                                                                                        setup
                                                                                                    '' ;
                                                                                            }
                                                                                    )
                                                                                    (
                                                                                        pkgs.writeShellApplication
                                                                                            {
                                                                                                name = "verify" ;
                                                                                                runtimeEnv.DIRECTORY = directory ;
                                                                                                runtimeInputs = [ pkgs.findutils pkgs.jq eval.config.output.failure ] ;
                                                                                                text =
                                                                                                    ''
                                                                                                        DIAGNOSTIC_FILES=()
                                                                                                        while IFS= read -r FILE
                                                                                                        do
                                                                                                            DIAGNOSTIC_FILES+=( "$FILE" )
                                                                                                        done < <( find "$DIRECTORY/unique" -mindepth 2 -maxdepth 2 -type f -name flag.jsonl )
                                                                                                        if (( ${ "$" }{#DIAGNOSTIC_FILES[@]} > 0 ))
                                                                                                        then
                                                                                                            jq --slurp '.' "${ "$" }{DIAGNOSTIC_FILES[@]}" >&2
                                                                                                            failure 6767643141947297
                                                                                                        fi
                                                                                                    '' ;
                                                                                            }
                                                                                    )
                                                                                ] ;
                                                                            users =
                                                                                {
                                                                                    groups.${ eval.config.output.group } = { } ;
                                                                                    users.user =
                                                                                        {
                                                                                            extraGroups = [ eval.config.output.group ] ;
                                                                                            isNormalUser = true ;
                                                                                            packages =
                                                                                                [
                                                                                                    (
                                                                                                        if builtins.typeOf config.inputs.check == "list" then
                                                                                                            pkgs.writeShellApplication
                                                                                                                {
                                                                                                                    name = "run" ;
                                                                                                                    runtimeEnv =
                                                                                                                        {
                                                                                                                            DIRECTORY = directory ;
                                                                                                                            FAILURE = builtins.toString 246 ;
                                                                                                                        } ;
                                                                                                                    runtimeInputs = [ eval.config.output eval.config.output.failure pkgs.jq ] ;
                                                                                                                    text =
                                                                                                                        let
                                                                                                                            generator =
                                                                                                                                index :
                                                                                                                                    ''
                                                                                                                                        if ! sequential "${ builtins.toString index }" ; then failure 6756941946521521 ${ builtins.toString index } ; fi
                                                                                                                                    '' ;
                                                                                                                            in
                                                                                                                                ''
                                                                                                                                    readonly DIRECTORY FAILURE
                                                                                                                                    ${ builtins.concatStringsSep "\n" ( builtins.genList generator ( builtins.length config.inputs.check ) ) }
                                                                                                                                '' ;
                                                                                                                }
                                                                                                        else if builtins.typeOf config.inputs.check == "null" then
                                                                                                            pkgs.writeShellApplication
                                                                                                                {
                                                                                                                    name = "run" ;
                                                                                                                    text = "" ;
                                                                                                                }
                                                                                                        else
                                                                                                            pkgs.writeShellApplication
                                                                                                                {
                                                                                                                    name = "run" ;
                                                                                                                    runtimeEnv =
                                                                                                                        {
                                                                                                                            DIRECTORY = directory ;
                                                                                                                            FAILURE = builtins.toString 246 ;
                                                                                                                        } ;
                                                                                                                    runtimeInputs = [ eval.config.output eval.config.output.failure pkgs.jq ] ;
                                                                                                                    text =
                                                                                                                        ''
                                                                                                                            readonly DIRECTORY FAILURE
                                                                                                                            if sequential ${ lib.escapeShellArgs config.inputs.check.arguments }
                                                                                                                            then
                                                                                                                                failure 1375661465585217
                                                                                                                            fi
                                                                                                                        '' ;
                                                                                                                }
                                                                                                    )
                                                                                                ] ;
                                                                                        } ;
                                                                                } ;
                                                                        } ;
                                                                } ;
                                                testScript =
                                                    ''
                                                        local.wait_for_unit("multi-user.target")
                                                        local.succeed("setup")
                                                        local.succeed("su --login user --command run")
                                                        local.succeed("verify")
                                                    '' ;
                                            } ;
                                    key = builtins.hashString "sha512" ( builtins.concatStringsSep "-" [ producer "check" ] ) ;
                                    options =
                                        {
                                            inputs =
                                                {
                                                    check =
                                                        lib.mkOption
                                                            {
                                                                type =
                                                                    let
                                                                        negative =
                                                                            lib.types.submodule
                                                                                {
                                                                                    options =
                                                                                        {
                                                                                            arguments = lib.mkOption { type = lib.types.listOf lib.types.str ; } ;
                                                                                            standard-error =
                                                                                                lib.mkOption
                                                                                                    {
                                                                                                        type =
                                                                                                            lib.types.addCheck
                                                                                                            lib.types.anything
                                                                                                            (
                                                                                                                standard-error :
                                                                                                                    let
                                                                                                                        eval = builtins.tryEval ( builtins.deepSeq ( builtins.toJSON standard-error ) true ) ;
                                                                                                                        in eval.success
                                                                                                            ) ;
                                                                                                    } ;
                                                                                            whitelist =
                                                                                                lib.mkOption
                                                                                                    {
                                                                                                        type =
                                                                                                            let
                                                                                                                type =
                                                                                                                    lib.types.submodule
                                                                                                                        {
                                                                                                                            options =
                                                                                                                                {
                                                                                                                                    arguments = lib.mkOption { type = lib.types.listOf lib.types.str ; } ;
                                                                                                                                    standard-error =
                                                                                                                                        lib.mkOption
                                                                                                                                            {
                                                                                                                                                type =
                                                                                                                                                    lib.types.addCheck
                                                                                                                                                    lib.types.anything
                                                                                                                                                    (
                                                                                                                                                        standard-error :
                                                                                                                                                            let
                                                                                                                                                                eval = builtins.tryEval ( builtins.deepSeq ( builtins.toJSON standard-error ) true ) ;
                                                                                                                                                                in eval.success
                                                                                                                                                    ) ;
                                                                                                                                            } ;
                                                                                                                                } ;
                                                                                                                        } ;
                                                                                                                in lib.types.listOf type ;
                                                                                                    } ;
                                                                                        } ;
                                                                                } ;
                                                                        in lib.types.oneOf [ ( lib.types.listOf lib.types.str ) negative lib.types.null ] ; } ;
                                                    setup = lib.mkOption { type = lib.types.str ; } ;
                                                } ;
                                            output = lib.mkOption { readOnly = true ; type = lib.types.package ; } ;
                                        } ;
                                } ;
                        checker =
                            { config , lib , pkgs , ... } :
                                {
                                    config.output =
                                        let
                                            eval =
                                                lib.evalModules
                                                    {
                                                        specialArgs = { inherit pkgs ; } ;
                                                        modules =
                                                            [
                                                                internal
                                                                (
                                                                    { ... } :
                                                                        {
                                                                            config.inputs =
                                                                                {
                                                                                    ceiling = config.inputs.ceiling ;
                                                                                    check = config.inputs.check ;
                                                                                    directory = config.inputs.directory ;
                                                                                    group = config.inputs.group ;
                                                                                    packages = config.inputs.packages ;
                                                                                } ;
                                                                        }
                                                                )
                                                            ] ;
                                                    } ;
                                            in eval.config.output ;
                                    key = builtins.hashString "sha512" ( builtins.concatStringsSep "-" [ producer "checker" ] ) ;
                                    options =
                                        {
                                            inputs =
                                                {
                                                    ceiling = lib.mkOption { default = 100 ; type = lib.types.ints.positive ; } ;
                                                    check =
                                                        {
                                                            directory = lib.mkOption { default = "/build/sequential/checker/${ producer }" ; type = lib.types.strMatching "/.*" ; } ;
                                                            invocations =
                                                                lib.mkOption
                                                                    {
                                                                        type =
                                                                            let
                                                                                type =
                                                                                    lib.types.submodule
                                                                                        {
                                                                                            options =
                                                                                                {
                                                                                                    arguments = lib.mkOption { type = lib.types.listOf lib.types.str ; } ;
                                                                                                    standard-error =
                                                                                                        lib.mkOption
                                                                                                            {
                                                                                                                type =
                                                                                                                    lib.types.addCheck
                                                                                                                    lib.types.anything
                                                                                                                    (
                                                                                                                        standard-error :
                                                                                                                            let
                                                                                                                                eval = builtins.tryEval ( builtins.deepSeq ( builtins.toJSON standard-error ) true ) ;
                                                                                                                                in eval.success
                                                                                                                    ) ;
                                                                                                            } ;
                                                                                                    standard-output =
                                                                                                        lib.mkOption
                                                                                                            {
                                                                                                                type =
                                                                                                                    lib.types.addCheck
                                                                                                                    lib.types.anything
                                                                                                                    (
                                                                                                                        standard-output :
                                                                                                                            let
                                                                                                                                eval = builtins.tryEval ( builtins.deepSeq ( builtins.toJSON standard-output ) true ) ;
                                                                                                                                in eval.success
                                                                                                                    ) ;
                                                                                                            } ;
                                                                                                    status = lib.mkOption { type = lib.types.ints.between 0 255 ; } ;
                                                                                                } ;
                                                                                        } ;
                                                                                in
                                                                                    lib.types.addCheck
                                                                                        ( lib.types.listOf type )
                                                                                        (
                                                                                            invocations :
                                                                                                builtins.length invocations ==
                                                                                                    builtins.length
                                                                                                        (
                                                                                                            lib.unique
                                                                                                                (
                                                                                                                    builtins.map
                                                                                                                        (
                                                                                                                            invocation :
                                                                                                                                {
                                                                                                                                    inherit ( invocation ) arguments ;
                                                                                                                                }
                                                                                                                        )
                                                                                                                        invocations
                                                                                                                )
                                                                                                        )
                                                                                        ) ;
                                                                    } ;
                                                            packages =
                                                                {
                                                                    coreutils = lib.mkOption { default = pkgs.coreutils ; type = lib.types.package ; } ;
                                                                    failure =
                                                                        lib.mkOption
                                                                            {
                                                                                default =
                                                                                    let
                                                                                        eval =
                                                                                            lib.evalModules
                                                                                                {
                                                                                                    specialArgs = { inherit pkgs ; } ;
                                                                                                    modules = [ failure.lib.user ] ;
                                                                                                } ;
                                                                                        in eval.config.output ;
                                                                                type = lib.types.package ;
                                                                            } ;
                                                                    jq = lib.mkOption { default = pkgs.jq ; type = lib.types.package ; } ;
                                                                } ;
                                                        } ;
                                                    directory = lib.mkOption { default = "/etc/sequential" ; type = lib.types.strMatching "/.*" ; } ;
                                                    group = lib.mkOption { default = "sequential" ; type = lib.types.strMatching "[a-z_][a-z0-9_-]*" ; } ;
                                                    packages =
                                                        {
                                                            coreutils = lib.mkOption { default = pkgs.coreutils ; type = lib.types.package ; } ;
                                                            failure =
                                                                lib.mkOption
                                                                    {
                                                                        default =
                                                                            let
                                                                                eval =
                                                                                    lib.evalModules
                                                                                        {
                                                                                            specialArgs = { inherit pkgs ; } ;
                                                                                            modules =
                                                                                                [
                                                                                                    failure.lib.checker
                                                                                                    (
                                                                                                        { ... } :
                                                                                                            {
                                                                                                                config.inputs.check =
                                                                                                                    {
                                                                                                                        directory = config.inputs.check.directory ;
                                                                                                                        invocations = config.inputs.whitelist ;
                                                                                                                    } ;
                                                                                                            }
                                                                                                    )
                                                                                                ] ;
                                                                                        } ;
                                                                                in eval.config.output ;
                                                                        type = lib.types.package ;
                                                                    } ;
                                                        } ;
                                                    whitelist =
                                                        lib.mkOption
                                                            {
                                                                default = [ ] ;
                                                                type =
                                                                    let
                                                                        type =
                                                                            lib.types.submodule
                                                                                {
                                                                                    options =
                                                                                        {
                                                                                            arguments = lib.mkOption { type = lib.types.listOf lib.types.str ; } ;
                                                                                            standard-error =
                                                                                                lib.mkOption
                                                                                                    {
                                                                                                        type =
                                                                                                            lib.types.addCheck
                                                                                                            lib.types.anything
                                                                                                            (
                                                                                                                standard-error :
                                                                                                                    let
                                                                                                                        eval = builtins.tryEval ( builtins.deepSeq ( builtins.toJSON standard-error ) true ) ;
                                                                                                                        in eval.success
                                                                                                            ) ;
                                                                                                    } ;
                                                                                            standard-input = lib.mkOption { type = lib.types.nullOr lib.types.str ; } ;
                                                                                        } ;
                                                                                } ;
                                                                        in lib.types.listOf type ;
                                                            } ;
                                                } ;
                                            output = lib.mkOption { readOnly = true ; type = lib.types.package ; } ;
                                        } ;
                                } ;
                        checks =
                            { lib , pkgs , config , ... } :
                                {
                                    config.output =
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
                                                                            check
                                                                            (
                                                                                { ... } :
                                                                                    {
                                                                                        config.inputs =
                                                                                            {
                                                                                                check = [ "99" "00" ] ;
                                                                                                setup =
                                                                                                    ''
                                                                                                        readonly SEQUENTIAL_DIRECTORY SEQUENTIAL_GROUP
                                                                                                        mkdir --parents "$SEQUENTIAL_DIRECTORY"
                                                                                                        DIRECTORY="$SEQUENTIAL_DIRECTORY"
                                                                                                        while [[ "$DIRECTORY" != / ]]
                                                                                                        do
                                                                                                            chmod o+x "$DIRECTORY"
                                                                                                            DIRECTORY="$( dirname "$DIRECTORY" )"
                                                                                                        done
                                                                                                        chmod o+x /
                                                                                                        touch "$SEQUENTIAL_DIRECTORY/lock" "$SEQUENTIAL_DIRECTORY/counter"
                                                                                                        echo 98 > "$SEQUENTIAL_DIRECTORY/counter"
                                                                                                        chgrp "$SEQUENTIAL_GROUP" "$SEQUENTIAL_DIRECTORY/lock" "$SEQUENTIAL_DIRECTORY/counter"
                                                                                                        chmod g+rw "$SEQUENTIAL_DIRECTORY/lock" "$SEQUENTIAL_DIRECTORY/counter"
                                                                                                    '' ;
                                                                                            } ;
                                                                                    }
                                                                            )
                                                                        ] ;
                                                                } ;
                                                        in eval.config.output ;
                                                description =
                                                    ''
                                                        verifies that the counter rolls over from its maximum value to zero
                                                    '' ;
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
                                                                            check
                                                                            (
                                                                                { ... } :
                                                                                    {
                                                                                        config.inputs =
                                                                                            {
                                                                                                check = [ "99" "00" ] ;
                                                                                                setup =
                                                                                                    ''
                                                                                                        readonly SEQUENTIAL_DIRECTORY SEQUENTIAL_GROUP
                                                                                                        mkdir --parents "$SEQUENTIAL_DIRECTORY"
                                                                                                        DIRECTORY="$SEQUENTIAL_DIRECTORY"
                                                                                                        while [[ "$DIRECTORY" != / ]]
                                                                                                        do
                                                                                                            chmod o+x "$DIRECTORY"
                                                                                                            DIRECTORY="$( dirname "$DIRECTORY" )"
                                                                                                        done
                                                                                                        chmod o+x /
                                                                                                        touch "$SEQUENTIAL_DIRECTORY/lock" "$SEQUENTIAL_DIRECTORY/counter"
                                                                                                        echo 998 > "$SEQUENTIAL_DIRECTORY/counter"
                                                                                                        chgrp "$SEQUENTIAL_GROUP" "$SEQUENTIAL_DIRECTORY/lock" "$SEQUENTIAL_DIRECTORY/counter"
                                                                                                        chmod g+rw "$SEQUENTIAL_DIRECTORY/lock" "$SEQUENTIAL_DIRECTORY/counter"
                                                                                                    '' ;
                                                                                            } ;
                                                                                    }
                                                                            )
                                                                        ] ;
                                                                } ;
                                                        in eval.config.output ;
                                                description =
                                                    ''
                                                        verifies that the counter recovers when its initial value exceeds the ceiling
                                                    '' ;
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
                                                                            check
                                                                            (
                                                                                { ... } :
                                                                                    {
                                                                                        config.inputs =
                                                                                            {
                                                                                                check =
                                                                                                    {
                                                                                                        arguments = [ ] ;
                                                                                                        standard-error = { arguments = [ "8718796487176393" "current is not a nonnegative integer" "-2" ] ; } ;
                                                                                                        whitelist =
                                                                                                            [
                                                                                                                {
                                                                                                                    arguments = [ "8718796487176393" "current is not a nonnegative integer" "-2" ] ;
                                                                                                                    standard-error = { arguments = [ "8718796487176393" "current is not a nonnegative integer" "-2" ] ; } ;
                                                                                                                }
                                                                                                            ] ;
                                                                                                    } ;
                                                                                                setup =
                                                                                                    ''
                                                                                                        readonly SEQUENTIAL_DIRECTORY SEQUENTIAL_GROUP
                                                                                                        mkdir --parents "$SEQUENTIAL_DIRECTORY"
                                                                                                        DIRECTORY="$SEQUENTIAL_DIRECTORY"
                                                                                                        while [[ "$DIRECTORY" != / ]]
                                                                                                        do
                                                                                                            chmod o+x "$DIRECTORY"
                                                                                                            DIRECTORY="$( dirname "$DIRECTORY" )"
                                                                                                        done
                                                                                                        chmod o+x /
                                                                                                        touch "$SEQUENTIAL_DIRECTORY/lock" "$SEQUENTIAL_DIRECTORY/counter"
                                                                                                        echo -2 > "$SEQUENTIAL_DIRECTORY/counter"
                                                                                                        chgrp "$SEQUENTIAL_GROUP" "$SEQUENTIAL_DIRECTORY/lock" "$SEQUENTIAL_DIRECTORY/counter"
                                                                                                        chmod g+rw "$SEQUENTIAL_DIRECTORY/lock" "$SEQUENTIAL_DIRECTORY/counter"
                                                                                                    '' ;
                                                                                            } ;
                                                                                    }
                                                                            )
                                                                        ] ;
                                                                } ;
                                                        in eval.config.output ;
                                                description =
                                                    ''
                                                        verifies that the counter rejects negative values
                                                    '' ;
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
                                                                            check
                                                                            (
                                                                                { ... } :
                                                                                    {
                                                                                        config.inputs =
                                                                                            {
                                                                                                check =
                                                                                                    {
                                                                                                        arguments = [ ] ;
                                                                                                        standard-error = { arguments = [ "3961295199533286" "unable to create or access lock file" ] ; } ;
                                                                                                        whitelist =
                                                                                                            [
                                                                                                                {
                                                                                                                    arguments = [ "3961295199533286" "unable to create or access lock file" ] ;
                                                                                                                    standard-error = { arguments = [ "3961295199533286" "unable to create or access lock file" ] ; } ;
                                                                                                                }
                                                                                                            ] ;
                                                                                                    } ;
                                                                                                setup = "" ;
                                                                                            } ;
                                                                                    }
                                                                            )
                                                                        ] ;
                                                                } ;
                                                        in eval.config.output ;
                                                description =
                                                    ''
                                                        verifies that sequential fails in the expected way when the lock file is unavailable
                                                    '' ;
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
                                                                            check
                                                                            (
                                                                                { ... } :
                                                                                    {
                                                                                        config.inputs =
                                                                                            {
                                                                                                check =
                                                                                                    {
                                                                                                        arguments = [ ] ;
                                                                                                        standard-error = { arguments = [ "4716196311945475" "unable to create or access counter file" ] ; } ;
                                                                                                        whitelist =
                                                                                                            [
                                                                                                                {
                                                                                                                    arguments = [ "4716196311945475" "unable to create or access counter file" ] ;
                                                                                                                    standard-error = { arguments = [ "4716196311945475" "unable to create or access counter file" ] ; } ;
                                                                                                                }
                                                                                                            ] ;
                                                                                                    } ;
                                                                                                setup =
                                                                                                    ''
                                                                                                        readonly SEQUENTIAL_DIRECTORY SEQUENTIAL_GROUP
                                                                                                        mkdir --parents "$SEQUENTIAL_DIRECTORY"
                                                                                                        DIRECTORY="$SEQUENTIAL_DIRECTORY"
                                                                                                        while [[ "$DIRECTORY" != / ]]
                                                                                                        do
                                                                                                            chmod o+x "$DIRECTORY"
                                                                                                            DIRECTORY="$( dirname "$DIRECTORY" )"
                                                                                                        done
                                                                                                        chmod o+x /
                                                                                                        touch "$SEQUENTIAL_DIRECTORY/lock"
                                                                                                        chgrp "$SEQUENTIAL_GROUP" "$SEQUENTIAL_DIRECTORY/lock"
                                                                                                        chmod g+rw "$SEQUENTIAL_DIRECTORY/lock"
                                                                                                    '' ;
                                                                                            } ;
                                                                                    }
                                                                            )
                                                                        ] ;
                                                                } ;
                                                        in eval.config.output ;
                                                description =
                                                    ''
                                                        verifies that sequential fails in the expected way when the counter file is unavailable
                                                    '' ;
                                            }
                                        ] ;
                                    key = builtins.hashString "sha512" ( builtins.concatStringsSep "-" [ producer "checks" ] ) ;
                                    options =
                                        {
                                            output =
                                                lib.mkOption
                                                    {
                                                        readOnly = true ;
                                                        type =
                                                            let
                                                                type =
                                                                    lib.types.submodule
                                                                        {
                                                                            options =
                                                                                {
                                                                                    check = lib.mkOption { type = lib.types.package ; } ;
                                                                                    description = lib.mkOption { type = lib.types.str ; } ;
                                                                                } ;
                                                                        } ;
                                                                in lib.types.listOf type ;
                                                    } ;
                                        } ;
                                } ;
                        internal =
                            { config , lib , options , pkgs , ... } :
                                {
                                    config.output =
                                        let
                                            check =
                                                pkgs.writeShellApplication
                                                    {
                                                        name = "sequential" ;
                                                        passthru =
                                                            {
                                                                directory = config.inputs.directory ;
                                                                group = config.inputs.group ;
                                                                failure = config.inputs.check.packages.failure ;
                                                            } ;
                                                        runtimeEnv =
                                                            {
                                                                DIRECTORY = config.inputs.check.directory ;
                                                                INVOCATIONS_FILE = builtins.toFile "invocations.json" ( builtins.toJSON config.inputs.check.invocations ) ;
                                                                PRODUCER = producer ;
                                                            } ;
                                                        runtimeInputs = [ implementation config.inputs.check.packages.coreutils config.inputs.check.packages.failure config.inputs.check.packages.jq ] ;
                                                        text =
                                                            ''
                                                                readonly INVOCATIONS_FILE PRODUCER
                                                                mkdir --parents "$DIRECTORY/unique"
                                                                INDEX=0
                                                                while ! mkdir "$DIRECTORY/unique/$INDEX" 2> /dev/null
                                                                do
                                                                    INDEX=$(( INDEX + 1 ))
                                                                done
                                                                readonly INDEX
                                                                cleanup ( ) {
                                                                    EXIT_CODE="$?"
                                                                    readonly EXIT_CODE
                                                                    if [[ "$EXIT_CODE" != 0 ]]
                                                                    then
                                                                        jq \
                                                                            --compact-output \
                                                                            --null-input \
                                                                            --sort-keys \
                                                                            --argjson EXIT_CODE "$EXIT_CODE" \
                                                                            --arg INVOCATIONS_FILE "$INVOCATIONS_FILE" \
                                                                            --arg PRODUCER "$PRODUCER" \
                                                                            --arg STAGE new-trap \
                                                                            '{
                                                                                "exit-code" : $EXIT_CODE ,
                                                                                "invocations-file" : $INVOCATIONS_FILE ,
                                                                                "producer" : $PRODUCER ,
                                                                                "stage" : $STAGE
                                                                            }' >> "$DIRECTORY/unique/$INDEX/flag.jsonl"
                                                                    fi
                                                                    if [[ -v OBSERVED_STATUS ]]
                                                                    then
                                                                        exit "$OBSERVED_STATUS"
                                                                    else
                                                                        failure 6359351679564492 "unexpected failure in serialization checker" "$EXIT_CODE"
                                                                    fi
                                                                }
                                                                trap cleanup EXIT
                                                                ARGUMENTS_JSON="$( jq --null-input --args --sort-keys '$ARGS.positional' "$@" )" || failure 5769847123637168
                                                                readonly ARGUMENTS_JSON
                                                                if [[ ! -t 0 ]]
                                                                then
                                                                    jq \
                                                                        --compact-output \
                                                                        --null-input \
                                                                        --sort-keys \
                                                                        --argjson INDEX "$INDEX" \
                                                                        --arg INVOCATIONS_FILE "$INVOCATIONS_FILE" \
                                                                        --arg PRODUCER "$PRODUCER" \
                                                                        --arg STAGE standard-input \
                                                                        '{
                                                                            "index" : $INDEX ,
                                                                            "invocations-file" : $INVOCATIONS_FILE ,
                                                                            "producer" : $PRODUCER ,
                                                                            "stage" : $STAGE
                                                                        }' >> "$DIRECTORY/unique/$INDEX/flag.jsonl"
                                                                fi
                                                                if sequential "$@" > "$DIRECTORY/unique/$INDEX/standard-output" 2> "$DIRECTORY/unique/$INDEX/standard-error"
                                                                then
                                                                    OBSERVED_STATUS="$?"
                                                                    readonly OBSERVED_STATUS
                                                                else
                                                                    OBSERVED_STATUS="$?"
                                                                    readonly OBSERVED_STATUS
                                                                fi
                                                                INVOCATIONS="$( jq --sort-keys '.' "$INVOCATIONS_FILE" )" || failure 6973372642534576 "$INVOCATIONS_FILE"
                                                                readonly INVOCATIONS
                                                                if [[ -s "$DIRECTORY/unique/$INDEX/standard-error" ]]
                                                                then
                                                                    HAS_STANDARD_ERROR=true
                                                                    readonly HAS_STANDARD_ERROR
                                                                    OBSERVED_STANDARD_ERROR="$( cat "$DIRECTORY/unique/$INDEX/standard-error" )" || failure 4181485764471777
                                                                    readonly OBSERVED_STANDARD_ERROR
                                                                else
                                                                    HAS_STANDARD_ERROR=false
                                                                    readonly HAS_STANDARD_ERROR
                                                                    OBSERVED_STANDARD_ERROR=""
                                                                    readonly OBSERVED_STANDARD_ERROR
                                                                fi
                                                                if [[ -s "$DIRECTORY/unique/$INDEX/standard-output" ]]
                                                                then
                                                                    HAS_STANDARD_OUTPUT=true
                                                                    readonly HAS_STANDARD_OUTPUT
                                                                    OBSERVED_STANDARD_OUTPUT="$( cat "$DIRECTORY/unique/$INDEX/standard-output" )" || failure 4434255729812529
                                                                    readonly OBSERVED_STANDARD_OUTPUT
                                                                else
                                                                    HAS_STANDARD_OUTPUT=true
                                                                    readonly HAS_STANDARD_OUTPUT
                                                                    OBSERVED_STANDARD_OUTPUT=null
                                                                    readonly OBSERVED_STANDARD_OUTPUT
                                                                fi
                                                                jq \
                                                                    --null-input \
                                                                    --sort-keys \
                                                                    --argjson ARGUMENTS "$ARGUMENTS_JSON" \
                                                                    --argjson INVOCATIONS "$INVOCATIONS" \
                                                                    '
                                                                        $INVOCATIONS
                                                                        | map(select(.arguments == $ARGUMENTS))
                                                                    ' > "$DIRECTORY/unique/$INDEX/invocations.json"
                                                                LENGTH="$( jq --raw-output 'length' "$DIRECTORY/unique/$INDEX/invocations.json" )" || failure 5926493817863178
                                                                readonly LENGTH
                                                                if [[ "$LENGTH" == 1 ]]
                                                                then
                                                                    EXPECTED_STANDARD_ERROR="$( jq --raw-output '.[0]["standard-error"]' "$DIRECTORY/unique/$INDEX/invocations.json" )" || failure 6824188863339297
                                                                    readonly EXPECTED_STANDARD_ERROR
                                                                    EXPECTED_STANDARD_OUTPUT="$( jq --raw-output '.[0]["standard-output"]' "$DIRECTORY/unique/$INDEX/invocations.json" )" || failure 7493375323162734
                                                                    readonly EXPECTED_STANDARD_OUTPUT
                                                                    EXPECTED_STATUS="$( jq '.[0]["status"]' "$DIRECTORY/unique/$INDEX/invocations.json" )" || failure 4153419643733523
                                                                    readonly EXPECTED_STATUS
                                                                    if [[ "$EXPECTED_STANDARD_ERROR" != "$OBSERVED_STANDARD_ERROR" ]] || [[ "$EXPECTED_STANDARD_OUTPUT" != "$OBSERVED_STANDARD_OUTPUT" ]] || [[ "$EXPECTED_STATUS" != "$OBSERVED_STATUS" ]]
                                                                    then
                                                                        jq \
                                                                            --null-input \
                                                                            --sort-keys \
                                                                            --argjson ARGUMENTS "$ARGUMENTS_JSON" \
                                                                            --arg EXPECTED_STANDARD_ERROR "$EXPECTED_STANDARD_ERROR" \
                                                                            --arg EXPECTED_STANDARD_OUTPUT "$EXPECTED_STANDARD_OUTPUT" \
                                                                            --argjson EXPECTED_STATUS "$EXPECTED_STATUS" \
                                                                            --argjson HAS_STANDARD_ERROR "$HAS_STANDARD_ERROR" \
                                                                            --argjson HAS_STANDARD_OUTPUT "$HAS_STANDARD_OUTPUT" \
                                                                            --argjson INDEX "$INDEX" \
                                                                            --arg OBSERVED_STANDARD_ERROR "$OBSERVED_STANDARD_ERROR" \
                                                                            --arg OBSERVED_STANDARD_OUTPUT "$OBSERVED_STANDARD_OUTPUT" \
                                                                            --argjson OBSERVED_STATUS "$OBSERVED_STATUS" \
                                                                            --arg PRODUCER "$PRODUCER" \
                                                                            --arg STAGE main \
                                                                            '{
                                                                                "arguments" : $ARGUMENTS ,
                                                                                "has-standard-error" : $HAS_STANDARD_ERROR ,
                                                                                "has-standard-output" : $HAS_STANDARD_OUTPUT ,
                                                                                "index" : $INDEX ,
                                                                                "producer" : $PRODUCER ,
                                                                                "stage" : $STAGE ,
                                                                                "expected" :
                                                                                    {
                                                                                        "standard-error" : $EXPECTED_STANDARD_ERROR ,
                                                                                        "standard-output" : $EXPECTED_STANDARD_OUTPUT ,
                                                                                        "status" : $EXPECTED_STATUS
                                                                                    } ,
                                                                                "observed" :
                                                                                    {
                                                                                        "standard-error" : $OBSERVED_STANDARD_ERROR ,
                                                                                        "standard-output" : $OBSERVED_STANDARD_OUTPUT ,
                                                                                        "status" : $OBSERVED_STATUS
                                                                                    }
                                                                            }' >> "$DIRECTORY/unique/$INDEX/flag.jsonl"
                                                                    fi
                                                                    printf '%s' "$EXPECTED_STANDARD_ERROR" >&2
                                                                    printf '%s' "$EXPECTED_STANDARD_OUTPUT"
                                                                else
                                                                    jq \
                                                                        --null-input \
                                                                        --sort-keys \
                                                                        --argjson ARGUMENTS "$ARGUMENTS_JSON" \
                                                                        --argjson HAS_STANDARD_ERROR "$HAS_STANDARD_ERROR" \
                                                                        --argjson HAS_STANDARD_OUTPUT "$HAS_STANDARD_OUTPUT" \
                                                                        --argjson INDEX "$INDEX" \
                                                                        --argjson INVOCATIONS "$INVOCATIONS" \
                                                                        --arg OBSERVED_STANDARD_ERROR "$OBSERVED_STANDARD_ERROR" \
                                                                        --arg OBSERVED_STANDARD_OUTPUT "$OBSERVED_STANDARD_OUTPUT" \
                                                                        --argjson OBSERVED_STATUS "$OBSERVED_STATUS" \
                                                                        --arg PRODUCER "$PRODUCER" \
                                                                        --arg STAGE main \
                                                                        '{
                                                                            "arguments" : $ARGUMENTS ,
                                                                            "has-standard-error" : $HAS_STANDARD_ERROR ,
                                                                            "has-standard-output" : $HAS_STANDARD_OUTPUT ,
                                                                            "index" : $INDEX ,
                                                                            "producer" : $PRODUCER ,
                                                                            "stage" : $STAGE ,
                                                                            "invocations" : $INVOCATIONS ,
                                                                            "observed" :
                                                                                {
                                                                                    "standard-error" : $OBSERVED_STANDARD_ERROR ,
                                                                                    "standard-output" : $OBSERVED_STANDARD_OUTPUT ,
                                                                                    "status" : $OBSERVED_STATUS
                                                                                }
                                                                        }' >> "$DIRECTORY/unique/$INDEX/flag.jsonl"
                                                                    printf '%s' "$OBSERVED_STANDARD_ERROR" >&2
                                                                    printf '%s' "$OBSERVED_STANDARD_OUTPUT"
                                                                fi
                                                            '' ;
                                                    } ;
                                            implementation =
                                                pkgs.writeShellApplication
                                                    {
                                                        name = "sequential" ;
                                                        passthru =
                                                            {
                                                                directory = config.inputs.directory ;
                                                                group = config.inputs.group ;
                                                            } ;
                                                        runtimeEnv =
                                                            {
                                                                CEILING = builtins.toString config.inputs.ceiling ;
                                                                COUNTER = "${ config.inputs.directory }/counter" ;
                                                                DIGITS = "%0${ builtins.toString ( builtins.stringLength ( builtins.toString ( config.inputs.ceiling - 1 ) ) ) }d" ;
                                                                GROUP = config.inputs.group ;
                                                                LOCK = "${ config.inputs.directory }/lock" ;
                                                            } ;
                                                        runtimeInputs = [ config.inputs.packages.coreutils config.inputs.packages.failure ] ;
                                                        text =
                                                            ''
                                                                readonly CEILING COUNTER DIGITS GROUP LOCK
                                                                if ! touch "$LOCK" > /dev/null 2>&1
                                                                then
                                                                    failure 3961295199533286 "unable to create or access lock file"
                                                                fi
                                                                if ! touch "$COUNTER" > /dev/null 2>&1
                                                                then
                                                                    failure 4716196311945475 "unable to create or access counter file"
                                                                fi
                                                                exec {CHANNEL}>> "$LOCK"
                                                                flock -x "$CHANNEL"
                                                                readonly CHANNEL
                                                                CURRENT="$( cat "$COUNTER" )" || failure 2396982287167615
                                                                readonly CURRENT
                                                                [[ "$CURRENT" =~ ^[0-9]+$ ]] || failure 8718796487176393 "current is not a nonnegative integer" "$CURRENT"
                                                                readonly NEXT=$(( ( CURRENT + 1 ) % CEILING ))
                                                                echo -n "$NEXT" > "$COUNTER"
                                                                # shellcheck disable=SC2059
                                                                printf "$DIGITS" "$NEXT"
                                                            '' ;
                                                    } ;
                                            in if config.inputs.check == null then implementation else check ;
                                    key = builtins.hashString "sha512" ( builtins.concatStringsSep "-" [ producer "internal" ] ) ;
                                    options =
                                        {
                                            inputs =
                                                {
                                                    ceiling = lib.mkOption { type = lib.types.ints.positive ; } ;
                                                    check =
                                                        lib.mkOption
                                                            {
                                                                type =
                                                                    let
                                                                        type =
                                                                            lib.types.submodule
                                                                                {
                                                                                    options =
                                                                                        {
                                                                                            directory = lib.mkOption { type = lib.types.strMatching "/.*" ; } ;
                                                                                            invocations =
                                                                                                lib.mkOption
                                                                                                    {
                                                                                                        type =
                                                                                                            let
                                                                                                                type =
                                                                                                                    lib.types.submodule
                                                                                                                        {
                                                                                                                            options =
                                                                                                                                {
                                                                                                                                    arguments = lib.mkOption { type = lib.types.listOf lib.types.str ; } ;
                                                                                                                                    standard-error =
                                                                                                                                        lib.mkOption
                                                                                                                                            {
                                                                                                                                                type =
                                                                                                                                                    lib.types.addCheck
                                                                                                                                                    lib.types.anything
                                                                                                                                                    (
                                                                                                                                                        standard-error :
                                                                                                                                                            let
                                                                                                                                                                eval = builtins.tryEval ( builtins.deepSeq ( builtins.toJSON standard-error ) true ) ;
                                                                                                                                                                in eval.success
                                                                                                                                                    ) ;
                                                                                                                                            } ;
                                                                                                                                    standard-output =
                                                                                                                                        lib.mkOption
                                                                                                                                            {
                                                                                                                                                type =
                                                                                                                                                    lib.types.addCheck
                                                                                                                                                    lib.types.anything
                                                                                                                                                    (
                                                                                                                                                        standard-output :
                                                                                                                                                            let
                                                                                                                                                                eval = builtins.tryEval ( builtins.deepSeq ( builtins.toJSON standard-output ) true ) ;
                                                                                                                                                                in eval.success
                                                                                                                                                    ) ;
                                                                                                                                            } ;
                                                                                                                                    status = lib.mkOption { type = lib.types.ints.between 0 255 ; } ;
                                                                                                                                } ;
                                                                                                                        } ;
                                                                                                                in
                                                                                                                    lib.types.addCheck
                                                                                                                        ( lib.types.listOf type )
                                                                                                                        (
                                                                                                                            invocations :
                                                                                                                                builtins.length invocations ==
                                                                                                                                    builtins.length
                                                                                                                                        (
                                                                                                                                            lib.unique
                                                                                                                                                (
                                                                                                                                                    builtins.map
                                                                                                                                                        (
                                                                                                                                                            invocation :
                                                                                                                                                                {
                                                                                                                                                                    inherit ( invocation ) arguments ;
                                                                                                                                                                }
                                                                                                                                                        )
                                                                                                                                                        invocations
                                                                                                                                                )
                                                                                                                                        )
                                                                                                                        ) ;
                                                                                                    } ;
                                                                                            packages =
                                                                                                {
                                                                                                    coreutils = lib.mkOption { type = lib.types.package ; } ;
                                                                                                    failure = lib.mkOption { type = lib.types.package ; } ;
                                                                                                    jq = lib.mkOption { type = lib.types.package ; } ;
                                                                                                } ;
                                                                                        } ;
                                                                                } ;
                                                                        in lib.types.nullOr type ;
                                                            } ;
                                                    directory = lib.mkOption { type = lib.types.strMatching "/.*" ; } ;
                                                    group = lib.mkOption { type = lib.types.strMatching "[a-z_][a-z0-9_-]*" ; } ;
                                                    packages =
                                                        {
                                                            coreutils = lib.mkOption { type = lib.types.package ; } ;
                                                            failure = lib.mkOption { type = lib.types.package ; } ;
                                                        } ;
                                                } ;
                                            output = lib.mkOption { readOnly = true ; type = lib.types.package ; } ;
                                        } ;
                                } ;
                        producer = "sequential" ;
                        user =
                            { config , lib , pkgs , ... } :
                                {
                                    config.output =
                                        let
                                            eval =
                                                lib.evalModules
                                                    {
                                                        specialArgs = { inherit pkgs ; } ;
                                                        modules =
                                                            [
                                                                internal
                                                                (
                                                                    { ... } :
                                                                        {
                                                                            config.inputs =
                                                                                {
                                                                                    ceiling = config.inputs.ceiling ;
                                                                                    check = null ;
                                                                                    directory = config.inputs.directory ;
                                                                                    group = config.inputs.group ;
                                                                                    packages = config.inputs.packages ;
                                                                                } ;
                                                                        }
                                                                )
                                                            ] ;
                                                    } ;
                                            in eval.config.output ;
                                    key = builtins.hashString "sha512" ( builtins.concatStringsSep "-" [ producer "user" ] ) ;
                                    options =
                                        {
                                            inputs =
                                                {
                                                    ceiling = lib.mkOption { default = 10000000000000000 ; type = lib.types.ints.positive ; } ;
                                                    directory = lib.mkOption { default = "/etc/sequential" ; type = lib.types.strMatching "/.*" ; } ;
                                                    group = lib.mkOption { default = "sequential" ; type = lib.types.strMatching "[a-z_][a-z0-9_-]*" ; } ;
                                                    packages =
                                                        {
                                                            coreutils = lib.mkOption { default = pkgs.coreutils ; type = lib.types.package ; } ;
                                                            failure =
                                                                lib.mkOption
                                                                    {
                                                                        default =
                                                                            let
                                                                                eval =
                                                                                    lib.evalModules
                                                                                        {
                                                                                            specialArgs = { inherit pkgs ; } ;
                                                                                            modules = [ failure.lib.user ] ;
                                                                                        } ;
                                                                                in eval.config.output ;
                                                                        type = lib.types.package ;
                                                                    } ;
                                                        } ;
                                                } ;
                                            output = lib.mkOption { readOnly = true ; type = lib.types.package ; } ;
                                        } ;
                                } ;
                        in { inherit check checker checks user ; } ;
            } ;
}
