# TODO
# implement the following assertion
#  module's config argument while defining config
# assert config.sequential.configuration.start < config.sequential.configuration.ceiling || builtins.throw ( builtins.toJSON { code = 6945753818668627 ; configuration = config.sequential.configuration ; message = "sequential.start must be less than sequential.ceiling" ; } ) ;
{
    inputs = { } ;
    outputs =
        { self } :
            {
                lib =
                    { input ? x : x , output ? x : x } :
                        output
                            (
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
                                                                    checks =
                                                                        [
                                                                            {
                                                                                check = check { standard-error = "1641172282565735" ; standard-output = "3615571166822774" ; status = 124 ; } ;
                                                                                description = "easy" ;
                                                                                enable = false ;
                                                                            }
                                                                        ] ;
                                                                    outputs =
                                                                        {
                                                                            check =
                                                                                { standard-error , standard-output , status } :
                                                                                    pkgs.testers.runNixOSTest
                                                                                        {
                                                                                            name = "check" ;
                                                                                            nodes.local =
                                                                                                { config , ... } :
                                                                                                    {
                                                                                                        config.environment.systemPackages =
                                                                                                            [
                                                                                                                (
                                                                                                                    pkgs.writeShellApplication
                                                                                                                        {
                                                                                                                            name = "execute" ;
                                                                                                                            runtimeEnv =
                                                                                                                                {
                                                                                                                                    CHECK_DIRECTORY = "/build/7155994121146513/sequential" ;
                                                                                                                                    STANDARD_ERROR_FILE = builtins.toFile "standard-error" standard-error ;
                                                                                                                                    STANDARD_OUTPUT_FILE = builtins.toFile "standard-output" standard-output ;
                                                                                                                                    STATUS = builtins.toString status ;
                                                                                                                                } ;
                                                                                                                            runtimeInputs = [ config.sequential.outputs.execute pkgs.coreutils pkgs.diffutils ] ;
                                                                                                                            text =
                                                                                                                                ''
                                                                                                                                    mkdir --parents "$CHECK_DIRECTORY/expected"
                                                                                                                                    cat "$STANDARD_ERROR_FILE" > "$CHECK_DIRECTORY/expected/standard-error"
                                                                                                                                    cat "$STANDARD_OUTPUT_FILE" > "$CHECK_DIRECTORY/expected/standard-output"
                                                                                                                                    echo "$STATUS" > "$CHECK_DIRECTORY/expected/status"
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
                                                                                                            ] ;
                                                                                                    } ;
                                                                                            testScript =
                                                                                                ''
                                                                                                    local.wait_for_unit("multiuser.target")
                                                                                                    local.succeed("${ config.sequential.outputs.setup }/bin/sequential")
                                                                                                    local.succeed("su --shell /bin/sh user --command execute")
                                                                                                '' ;
                                                                                        } ;
                                                                            execute =
                                                                                pkgs.writeShellApplication
                                                                                    {
                                                                                        name = "sequential" ;
                                                                                        runtimeEnv =
                                                                                            {
                                                                                                CEILING = builtins.toString config.sequential.configuration.ceiling ;
                                                                                                DIGITS = "%0${ builtins.toString ( builtins.stringLength ( builtins.toString ( config.sequential.configuration.ceiling - 1 ) ) ) }d" ;
                                                                                                CHANNEL = builtins.toString 113 ;
                                                                                                COUNTER = "${ config.sequential.configuration.directory }/counter" ;
                                                                                                DIRECTORY = config.sequential.configuration.directory ;
                                                                                                GROUP = config.sequential.configuration.group ;
                                                                                                LOCK = "${ config.sequential.configuration.directory }/lock" ;
                                                                                                START = builtins.toString config.sequential.configuration.start ;
                                                                                            } ;
                                                                                        runtimeInputs = [ pkgs.coreutils pkgs.util-linux ] ;
                                                                                        text =
                                                                                            ''
                                                                                                readonly CEILING DIGITS CHANNEL COUNTER DIRECTORY GROUP LOCK START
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
                                                                                                    exec "$CHANNEL">> "$LOCK"
                                                                                                    flock -x "$CHANNEL"
                                                                                                    readonly CURRENT="$( cat "$COUNTER" )"
                                                                                                    [[ "$CURRENT" =~ ^[0-9]+$ ]] || exit 1
                                                                                                    readonly NEXT=$(( ( CURRENT + 1 ) % CEILING ))
                                                                                                    echo -n "$NEXT" > "$COUNTER"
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
                                                                                                CHANNEL = builtins.toString 129 ;
                                                                                                COUNTER = "${ config.sequential.configuration.directory }/counter" ;
                                                                                                DIRECTORY = config.sequential.configuration.directory ;
                                                                                                GROUP = config.sequential.configuration.group ;
                                                                                                LOCK = "${ config.sequential.configuration.directory }/lock" ;
                                                                                                START = builtins.toString config.sequential.configuration.start ;
                                                                                            } ;
                                                                                        runtimeInputs = [ pkgs.coreutils pkgs.util-linux ] ;
                                                                                        text =
                                                                                            ''
                                                                                                readonly CHANNEL COUNTER DIRECTORY GROUP LOCK START
                                                                                                mkdir --parents "$DIRECTORY"
                                                                                                touch "$LOCK"
                                                                                                chown "root:$GROUP" "$LOCK"
                                                                                                chmod 0660 "$LOCK"
                                                                                                exec "$CHANNEL">> "$LOCK"
                                                                                                flock -x "$CHANNEL"
                                                                                                chown "root:$GROUP" "$DIRECTORY"
                                                                                                chmod 0750 "$DIRECTORY"
                                                                                                if [[ ! -f "$COUNTER" ]]
                                                                                                then
                                                                                                    echo -n "$START" > "$COUNTER"
                                                                                                fi
                                                                                                chown "root:$GROUP" "$COUNTER"
                                                                                                chmod 0660 "$COUNTER"
                                                                                            '' ;
                                                                                    } ;
                                                                        } ;
                                                                } ;
                                                        } ;
                                                    key = "9335265957515386" ;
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
                                                                                    in lib.types.anything ; # lib.types.listOf type ;
                                                                    } ;
                                                            configuration =
                                                                {
                                                                    ceiling = lib.mkOption { default = 10000000000000000 ; type = lib.types.ints.positive ; } ;
                                                                    directory = lib.mkOption { default = "/etc/sequential" ; type = lib.types.strMatching "/.*" ; } ;
                                                                    group = lib.mkOption { default = "sequential" ; type = lib.types.strMatching "[a-z_][a-z0-9_-]*" ; } ;
                                                                    start = lib.mkOption { default = 0 ; type = lib.types.ints.between 0 2147483647 ; } ;
                                                                } ;
                                                            outputs =
                                                                {
                                                                    check = lib.mkOption { readOnly = true ; type = lib.types.functionTo lib.types.package ; } ;
                                                                    execute = lib.mkOption { readOnly = true ; type = lib.types.package ; } ;
                                                                    setup = lib.mkOption { readOnly = true ; type = lib.types.package ; } ;
                                                                } ;
                                                        } ;
                                                }
                            ) ;
            } ;
}