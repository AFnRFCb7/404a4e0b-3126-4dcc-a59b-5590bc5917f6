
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
                                    config.output =
                                        pkgs.testers.runNixOSTest
                                            {
                                                name = "check" ;
                                                nodes.local =
                                                    { ... } :
                                                        {
                                                            config =
                                                                let
                                                                    directory = "/build/sequential/checker/${ producer }" ;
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
                                                                                                    config.inputs.check =
                                                                                                        {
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
                                                                                                                            arguments = [ ] ;
                                                                                                                            standard-error = config.inputs.check ;
                                                                                                                            standard-output = "" ;
                                                                                                                            status = 99 ;
                                                                                                                        }
                                                                                                                    ] ;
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
                                                                                                                    runtimeInputs = [ eval.config.output pkgs.jq ] ;
                                                                                                                    text =
                                                                                                                        let
                                                                                                                            generator =
                                                                                                                                index :
                                                                                                                                    ''
                                                                                                                                        if ! sequential "${ builtins.toString index }" ; then jq --null-input --arg STAGE yes-failure '{ "stage" : $STAGE }' >&2 ; exit "$FAILURE" ; elif [[ -f "$DIRECTORY/flag.jsonl" ]] ; then jq --arg STAGE flag '{ "stage" : $STAGE , "flag" : . }' "$DIRECTORY/flag.jsonl" >&2 ; fi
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
                                                                                                                    runtimeInputs = [ eval.config.output pkgs.jq ] ;
                                                                                                                    text =
                                                                                                                        ''
                                                                                                                            readonly DIRECTORY FAILURE
                                                                                                                            if sequential
                                                                                                                            then
                                                                                                                                jq --null-input --arg STAGE no-failure '{ "stage" : $STAGE }' >&2
                                                                                                                                exit "$FAILURE"
                                                                                                                            elif [[ -f "$DIRECTORY/flag.jsonl" ]]
                                                                                                                            then
                                                                                                                                jq --arg STAGE flag '{ "stage" : $STAGE , "flag" : . }' "$DIRECTORY/flag.jsonl" >&2
                                                                                                                                exit "$FAILURE"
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
                                                    '' ;
                                            } ;
                                    key = builtins.hashString "sha512" ( builtins.concatStringsSep "-" [ producer "check" ] ) ;
                                    options =
                                        {
                                            inputs =
                                                {
                                                    check = lib.mkOption { type = lib.types.oneOf [ ( lib.types.listOf lib.types.str ) lib.types.str lib.types.null ] ; } ;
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
                                                            errors =
                                                                {
                                                                    arguments = lib.mkOption { default = 224 ; type = lib.types.ints.between 210 232 ; } ;
                                                                    invocations = lib.mkOption { default = 247 ; type = lib.types.ints.between 233 255 ; } ;
                                                                    standard-error = lib.mkOption { default = 203 ; type = lib.types.ints.between 187 209 ; } ;
                                                                } ;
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
                                                                                                    standard-error = lib.mkOption { type = lib.types.str ; } ;
                                                                                                    standard-output = lib.mkOption { type = lib.types.str ; } ;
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
                                                                                                                config.inputs.check.invocations =
                                                                                                                    [
                                                                                                                        {
                                                                                                                            arguments = [ "3961295199533286" "unable to create or access lock file" ] ;
                                                                                                                            standard-error = builtins.toJSON { arguments = [ "3961295199533286" "unable to create or access lock file" ] ; } ;
                                                                                                                            standard-input = null ;
                                                                                                                        }
                                                                                                                        {
                                                                                                                            arguments = [ "4716196311945475" "unable to create or access counter file" ] ;
                                                                                                                            standard-error = builtins.toJSON { arguments = [ "4716196311945475" "unable to create or access counter file" ] ; } ;
                                                                                                                            standard-input = null ;
                                                                                                                        }
                                                                                                                    ] ;
                                                                                                            }
                                                                                                    )
                                                                                                ] ;
                                                                                        } ;
                                                                                in eval.config.output ;
                                                                        type = lib.types.package ;
                                                                    } ;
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
                                                                                                check = [ "9999" "0000" ] ;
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
                                                                                                        echo 9998 > "$SEQUENTIAL_DIRECTORY/counter"
                                                                                                        chgrp "$SEQUENTIAL_GROUP" "$SEQUENTIAL_DIRECTORY/lock" "$SEQUENTIAL_DIRECTORY/counter"
                                                                                                        chmod g+rw "$SEQUENTIAL_DIRECTORY/lock" "$SEQUENTIAL_DIRECTORY/counter"
                                                                                                    '' ;
                                                                                            } ;
                                                                                    }
                                                                            )
                                                                        ] ;
                                                                } ;
                                                        in eval.config.output ;
                                                description = "" ;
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
                                                            } ;
                                                        runtimeEnv =
                                                            {
                                                                ARGUMENTS_EXIT_CODE = builtins.toString config.inputs.check.errors.arguments ;
                                                                DIRECTORY = config.inputs.check.directory ;
                                                                INVOCATIONS_EXIT_CODE = builtins.toString config.inputs.check.errors.invocations ;
                                                                INVOCATIONS_FILE = builtins.toFile "invocations.json" ( builtins.toJSON config.inputs.check.invocations ) ;
                                                                PRODUCER = producer ;
                                                                STANDARD_ERROR_EXIT_CODE = builtins.toString config.inputs.check.errors.standard-error ;
                                                            } ;
                                                        runtimeInputs = [ implementation config.inputs.check.packages.coreutils config.inputs.check.packages.failure config.inputs.check.packages.jq ] ;
                                                        text =
                                                            ''
                                                                readonly ARGUMENTS_EXIT_CODE DIRECTORY INVOCATIONS_EXIT_CODE INVOCATIONS_FILE PRODUCER STANDARD_ERROR_EXIT_CODE
                                                                mkdir --parents "$DIRECTORY"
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
                                                                            }' >> "$DIRECTORY/flag.jsonl"
                                                                    fi
                                                                    if [[ -v STATUS ]]
                                                                    then
                                                                        exit "$STATUS"
                                                                    else
                                                                        failure 6359351679564492 "unexpected failure in serialization checker" "$EXIT_CODE"
                                                                    fi
                                                                }
                                                                trap cleanup EXIT
                                                                ARGUMENTS_JSON="$( jq --null-input --args --sort-keys '$ARGS.positional' "$@" )" || failure 5769847123637168
                                                                readonly ARGUMENTS_JSON
                                                                mkdir --parents "$DIRECTORY/invocations"
                                                                INDEX=0
                                                                while ! mkdir "$DIRECTORY/invocations/$INDEX" 2> /dev/null
                                                                do
                                                                    INDEX=$(( INDEX + 1 ))
                                                                done
                                                                readonly INDEX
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
                                                                        }' >> "$DIRECTORY/flag.jsonl"
                                                                fi
                                                                if sequential "$@" > "$DIRECTORY/invocations/$INDEX/standard-output" 2> "$DIRECTORY/invocations/$INDEX/standard-error"
                                                                then
                                                                    STATUS="$?"
                                                                    readonly STATUS
                                                                else
                                                                    STATUS="$?"
                                                                    readonly STATUS
                                                                fi
                                                                INVOCATIONS="$( jq '.' "$INVOCATIONS_FILE" )" || failure 6973372642534576 "$INVOCATIONS_FILE"
                                                                readonly INVOCATIONS
                                                                if [[ -s "$DIRECTORY/invocations/$INDEX/standard-error" ]]
                                                                then
                                                                    STANDARD_ERROR="$( jq '.' "$DIRECTORY/invocations/$INDEX/standard-error" )" || failure 3245979967345232 "$DIRECTORY/invocations/$INDEX/standard-error"
                                                                else
                                                                    STANDARD_ERROR=""
                                                                fi
                                                                readonly STANDARD_ERROR
                                                                if ! jq \
                                                                    --null-input \
                                                                    --exit-status \
                                                                    --sort-keys \
                                                                    --argjson ARGUMENTS "$ARGUMENTS_JSON" \
                                                                    --argjson INVOCATIONS "$INVOCATIONS" \
                                                                    --argjson STANDARD_ERROR "$STANDARD_ERROR" \
                                                                    --rawfile STANDARD_OUTPUT "$DIRECTORY/invocations/$INDEX/standard-output" \
                                                                    --argjson STATUS "$STATUS" \
                                                                    '
                                                                        {
                                                                            "arguments" : $ARGUMENTS ,
                                                                            "standard-error" : $STANDARD_ERROR ,
                                                                            "standard-output" : $STANDARD_OUTPUT ,
                                                                            "status" : $STATUS
                                                                        } as $observed | any($INVOCATIONS[]; . == $observed)
                                                                    '
                                                                then
                                                                    jq \
                                                                        --null-input \
                                                                        --sort-keys \
                                                                        --argjson ARGUMENTS "$ARGUMENTS_JSON" \
                                                                        --argjson INDEX "$INDEX" \
                                                                        --argjson "INVOCATIONS" "$INVOCATIONS" \
                                                                        --arg PRODUCER "$PRODUCER" \
                                                                        --arg STAGE main \
                                                                        --argjson STANDARD_ERROR "$STANDARD_ERROR" \
                                                                        --rawfile STANDARD_OUTPUT "$DIRECTORY/invocations/$INDEX/standard-output" \
                                                                        --argjson STATUS "$STATUS" \
                                                                        '{
                                                                            "index" : $INDEX ,
                                                                            "invocations" : $INVOCATIONS ,
                                                                            "producer" : $PRODUCER ,
                                                                            "stage" : $STAGE ,
                                                                            "target" :
                                                                                {
                                                                                    "arguments" : $ARGUMENTS ,
                                                                                    "standard-output" : $STANDARD_OUTPUT ,
                                                                                    "standard-error" : $STANDARD_ERROR ,
                                                                                    "status" : $STATUS
                                                                                }
                                                                        }' >> "$DIRECTORY/flag.jsonl"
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
                                                                [[ "$CURRENT" =~ ^[0-9]+$ ]] || exit 1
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
                                                                                            errors =
                                                                                                {
                                                                                                    arguments = lib.mkOption { type = lib.types.ints.between 210 232 ; } ;
                                                                                                    invocations = lib.mkOption { type = lib.types.ints.between 233 255 ; } ;
                                                                                                    standard-error = lib.mkOption { type = lib.types.ints.between 187 209 ; } ;
                                                                                                } ;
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
                                                                                                                                    standard-error = lib.mkOption { type = lib.types.str ; } ;
                                                                                                                                    standard-output = lib.mkOption { type = lib.types.str ; } ;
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
                                    key = builtins.hashString "sha512" ( builtins.concatStringsSep "-" [ producer "internal" ] ) ;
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
                                                                                            modules = [ failure.user ] ;
                                                                                        } ;
                                                                                in eval.config.output ;
                                                                        type = lib.types.package ;
                                                                    } ;
                                                        } ;
                                                } ;
                                            output = lib.mkOption { readOnly = true ; type = lib.types.package ; } ;
                                        } ;
                                } ;
                        in
                            {
                                check = check ;
                                checker = checker ;
                                checks = checks ;
                                user = user ;
                            } ;
            } ;
}
