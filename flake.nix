{
    inputs = { } ;
    outputs =
        { self } :
            {
                lib =
                    { input ? x : x , output ? x : x } :
                        let
                            check =
                                system : runNixOSTest :
                                    {
                                        ceiling ,
                                        directory ,
                                        group ,
                                        start
                                    } @arguments :
                                    {
                                        current ,
                                        next
                                    } :
                                        runNixOSTest
                                            {
                                                name = "check" ;
                                                nodes.client =
                                                    { config , pkgs , ... } :
                                                        {
                                                            config =
                                                                {
                                                                    environment.systemPackages =
                                                                        [
                                                                            (
                                                                                pkgs.writeShellApplication
                                                                                    {
                                                                                        name = "setup" ;
                                                                                        runtimeInputs = [ config.sequential.packages.setup ] ;
                                                                                        text = "sequential" ;
                                                                                    }
                                                                            )
                                                                            (
                                                                                pkgs.writeShellApplication
                                                                                    {
                                                                                        name = "use" ;
                                                                                        runtimeInputs = [ config.sequential.packages.use ] ;
                                                                                        text =
                                                                                            ''
                                                                                                CURRENT="$( sequential )"
                                                                                                if [[ "$CURRENT" != "${ current }" ]]
                                                                                                then
                                                                                                    echo "current is not right"
                                                                                                    exit 9
                                                                                                fi
                                                                                                NEXT="$( sequential )"
                                                                                                if [[ "$NEXT" != "${ next }" ]]
                                                                                                then
                                                                                                    echo "next is not right"
                                                                                                    exit 9
                                                                                                fi
                                                                                            '' ;
                                                                                    }
                                                                            )
                                                                        ] ;
                                                                    sequential = arguments ;
                                                                    users.users =
                                                                        {
                                                                            allowed = { extraGroups = [ group ] ; isRegularUser = true ; } ;
                                                                            not-allowed = { isRegularUser = true ; } ;
                                                                        } ;
                                                                } ;
                                                            imports = [ implementation ] ;
                                                        } ;
                                                testScript =
                                                    ''
                                                        client.wait_for_unit("multi-user.target")
                                                        client.succeed("setup")
                                                        client.failure("su -s /bin/sh -c use not-allowed")
                                                        client.succeed("su -s /bin/sh -c use allowed")
                                                    '' ;
                                            } ;
                            implementation =
                                { pkgs , config , ... } @module :
                                    let
                                        identified = input module ;
                                        in
                                            with identified ;
                                                {
                                                    config =
                                                        {
                                                            assertions =
                                                                [
                                                                    {
                                                                        assertion = config.sequential.start < config.sequential.ceiling ;
                                                                        message = "sequential.start must be less than sequential.ceiling" ;
                                                                    }
                                                                ] ;
                                                            sequential.packages =
                                                                {
                                                                    setup =
                                                                        pkgs.writeShellApplication
                                                                            {
                                                                                name = "sequential" ;
                                                                                runtimeInputs = [ pkgs.coreutils pkgs.util-linux ] ;
                                                                                text =
                                                                                    ''
                                                                                        mkdir --parents "${ config.sequential.directory }"
                                                                                        touch "${ config.sequential.directory }/lock"
                                                                                        chown root:${ config.sequential.group } "${ config.sequential.directory }/lock"
                                                                                        chmod 0660 "${ config.sequential.directory }/lock"
                                                                                        exec 187>> "${ config.sequential.directory }/lock"
                                                                                        flock -x 187
                                                                                        chown root:${ config.sequential.group } "${ config.sequential.directory }"
                                                                                        chmod 0750 "${ config.sequential.directory }"
                                                                                        if [[ ! -f "${ config.sequential.directory }/counter" ]]
                                                                                        then
                                                                                            echo -n ${ builtins.toString config.sequential.start } > "${ config.sequential.directory }/counter"
                                                                                        fi
                                                                                        chown root:${ config.sequential.group } "${ config.sequential.directory }/counter"
                                                                                        chmod 0660 "${ config.sequential.directory }/counter"
                                                                                    '' ;
                                                                            } ;
                                                                    use =
                                                                        pkgs.writeShellApplication
                                                                            {
                                                                                name = "sequential" ;
                                                                                runtimeInputs = [ pkgs.coreutils pkgs.util-linux ] ;
                                                                                text =
                                                                                    ''
                                                                                        if [[ ! -d "${ config.sequential.directory }" ]]
                                                                                        then
                                                                                            echo "ERROR:  sequential has not been initialized.  ${ config.sequential.directory } does not exist"
                                                                                            exit 9
                                                                                        else
                                                                                            if ! touch "${ config.sequential.directory }/lock" > /dev/null 2>&1
                                                                                            then
                                                                                                echo "ERROR:  sequential has not been initialized.  ${ config.sequential.directory }/lock is untouchable" >&2
                                                                                                exit 9
                                                                                            fi
                                                                                            if ! touch "${ config.sequential.directory }/counter" > /dev/null 2>&1
                                                                                            then
                                                                                                echo "ERROR:  sequential has not been initialized.  ${ config.sequential.directory }/counter is untouchable" >&2
                                                                                                exit 9
                                                                                            fi
                                                                                            exec 196>> "${ config.sequential.directory }/lock"
                                                                                            flock -x 196
                                                                                            CURRENT="$( cat "${ config.sequential.directory }/counter" )"
                                                                                            [[ "$CURRENT" =~ ^[0-9]+$ ]] || exit 1
                                                                                            NEXT=$(( ( CURRENT + 1 ) % ${ builtins.toString config.sequential.ceiling } ))
                                                                                            echo -n "$NEXT" > "${ config.sequential.directory }/counter"
                                                                                            printf '%0${ builtins.toString ( builtins.stringLength ( builtins.toString ( config.sequential.ceiling - 1 ) ) ) }d' "$CURRENT"
                                                                                        fi
                                                                                    '' ;
                                                                            } ;
                                                                } ;
                                                            users.groups.${ config.sequential.group } = { } ;
                                                        } ;
                                                    key = "1162366317762352" ;
                                                    options.sequential =
                                                        {
                                                            ceiling = lib.mkOption { default = 10000000000000000 ; type = lib.types.ints.positive ; } ;
                                                            directory = lib.mkOption { default = "/etc/sequential" ; type = lib.types.strMatching "/.*" ; } ;
                                                            group = lib.mkOption { default = "sequential" ; type = lib.types.strMatching "[a-z_][a-z0-9_-]*" ; } ;
                                                            packages =
                                                                {
                                                                    setup = lib.mkOption { readOnly = true ; type = lib.types.package ; } ;
                                                                    use = lib.mkOption { readOnly = true ; type = lib.types.package ; } ;
                                                                } ;
                                                            start = lib.mkOption { default = 0 ; type = lib.types.ints.between 0 2147483647 ; } ;
                                                        } ;
                                                } ;
                            in
                                {
                                    check = check ;
                                    checks =
                                        system : runNixOSTest :
                                            {
                                                normal = check system runNixOSTest { ceiling = 133130 ; directory = "/build/sequential" ; group = "sequential-130" ; start = 104 ; } { current = "000104" ; next = "000105" ; } ;
                                                overflow = check system runNixOSTest { ceiling = 133130 ; directory = "/build/sequential" ; group = "sequential-189" ; start = 104 ; } { current = "133129" ; next = "000000" ; } ;
                                            } ;
                                    implementation = output implementation ;
                                } ;
            } ;
}