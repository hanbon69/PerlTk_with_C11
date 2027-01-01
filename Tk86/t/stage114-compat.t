use v5.44;
use Test::More;
use File::Temp qw(tempfile);
use Tk86::MainWindow;
use Tk86::CmdLine  ();
use Tk86::English  qw(TOP BOTH LEFT RIGHT SUNKEN RAISED NORMAL WITHDRAW INSERT);
use Tk86::LabRadio ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 stage114' );

# 1. Tk86::English compatibility constants.
{
    is ( TOP (),      'top',      'English TOP constant' );
    is ( BOTH (),     'both',     'English BOTH constant' );
    is ( LEFT (),     'left',     'English LEFT constant' );
    is ( RIGHT (),    'right',    'English RIGHT constant' );
    is ( SUNKEN (),   'sunken',   'English SUNKEN constant' );
    is ( RAISED (),   'raised',   'English RAISED constant' );
    is ( NORMAL (),   'normal',   'English NORMAL constant' );
    is ( WITHDRAW (), 'withdraw', 'English WITHDRAW constant' );
    is ( INSERT (),   'insert',   'English INSERT constant' );

    my @export = @Tk86::English::EXPORT;
    is ( scalar(@export), 261, 'English exports Tk 8.4 constant count' );
    my @bad;
    for my $entry (@export) {
        my $name = $entry;
        $name =~ s/\A&//;
        next if $name eq 'END' || $name eq 'SAVEUNDER';
        my $code = Tk86::English->can ($name);
        if ( !$code ) {
            push @bad, "$name:missing";
            next;
        }
        my $value = eval { $code-> () };
        push @bad, "$name:" . ( defined($value) ? $value : 'undef' )
            if $@ || !defined($value) || $value ne lc($name);
    }
    is_deeply ( \@bad, [], 'English all exported constants return lowercase names' );
    ok ( ( grep { $_ eq 'END'       || $_ eq '&END' } @export ), 'English END export is listed' );
    ok ( ( grep { $_ eq 'SAVEUNDER' || $_ eq '&SAVEUNDER' } @export ),
        'English SAVEUNDER export is listed' );
    is ( Tk86::English::CHECKBUTTON (), 'checkbutton', 'English CHECKBUTTON constant' );
    is ( Tk86::English::CANVASX (),     'canvasx',     'English CANVASX constant' );
    is ( Tk86::English::WORDSTART (),   'wordstart',   'English WORDSTART constant' );
    is ( Tk86::English::YVIEW (),       'yview',       'English YVIEW constant' );
}

# 2. Tk86::LabRadio compatibility shim loads LabRadiobutton.
{
    ok ( defined &Tk86::LabRadiobutton::new, 'LabRadio shim loads LabRadiobutton class' );
    my $radio = $mw->LabRadiobutton ( -radiobuttons => [ 'One', 'Two' ] );
    isa_ok ( $radio, 'Tk86::LabRadiobutton', 'LabRadiobutton constructor after LabRadio shim' );
    is     ( $radio->cget ('-value'), 'Two', 'LabRadiobutton default value remains last label' );
    $radio->destroy;
}

# 3. Tk86::CmdLine constructor, argument parsing, aliases, and queries.
{
    my $cmd = Tk86::CmdLine->new;
    isa_ok ( $cmd, 'Tk86::CmdLine', 'CmdLine constructor' );
    is (
        ref(
            $cmd->SetArguments (
                '-name',     'stage114app',   '-title', 'Stage114Title',
                '-geometry', '300x200+10+20', '-bg',    'red',
                '-fg',       'blue',          '-font',  'Courier 12',
                '-xrm',      'Foo*Bar:baz',
            )
        ),
        'Tk86::CmdLine',
        'CmdLine SetArguments returns object'
    );

    is_deeply (
        [ $cmd->GetArguments ],
        [
            '-name',       'stage114app',   '-title',      'Stage114Title',
            '-geometry',   '300x200+10+20', '-background', 'red',
            '-foreground', 'blue',          '-font',       'Courier 12',
            '-xrm',        'Foo*Bar:baz',
        ],
        'CmdLine GetArguments returns parsed command list'
    );
    is ( $cmd->cget ('-name'),    'stage114app',   'CmdLine cget name' );
    is ( $cmd->cget ('-class'),   'Stage114app',   'CmdLine cget default class from name' );
    is ( $cmd->cget ('-title'),   'Stage114Title', 'CmdLine cget title' );
    is ( $cmd->cget ('-missing'), undef,           'CmdLine cget missing option undef' );

    my $args = $cmd->CreateArgs;
    is ( ref($args),      'HASH',          'CmdLine CreateArgs returns hashref' );
    is ( $args->{-name},  'stage114app',   'CmdLine CreateArgs name' );
    is ( $args->{-class}, 'Stage114app',   'CmdLine CreateArgs class' );
    is ( $args->{-title}, 'Stage114Title', 'CmdLine CreateArgs title' );

    my $equals = Tk86::CmdLine->new;
    $equals->SetArguments ( '--title=EqualsTitle', '--bg=green' );
    is ( $equals->cget ('-title'), 'EqualsTitle', 'CmdLine --option=value title' );
    is_deeply (
        [ $equals->GetArguments ],
        [ '-title', 'EqualsTitle', '-background', 'green' ],
        'CmdLine --option=value command normalization'
    );

    my $aliases = Tk86::CmdLine->new;
    $aliases->SetArguments (
        '-display',      'display1', '-class', 'AliasClass',
        '-iconposition', '5,6',      '-motif', '-synchronous',
        '-iconic',
    );
    is ( $aliases->cget ('-screen'), 'display1',   'CmdLine display alias maps screen' );
    is ( $aliases->cget ('-class'),  'AliasClass', 'CmdLine class config' );
    is_deeply (
        [ $aliases->GetArguments ],
        [
            '-screen',       'display1', '-class', 'AliasClass',
            '-iconposition', '5,6',      '-motif', '-synchronous',
            '-iconic'
        ],
        'CmdLine flag and alias command list'
    );

    my $process = Tk86::CmdLine->new;
    ok ( defined $process->can ('process'), 'CmdLine process alias exists' );
    is ( ref( $process->process ( '-bg', 'yellow' ) ),
        'Tk86::CmdLine', 'CmdLine process alias returns object' );
    is_deeply (
        [ $process->GetArguments ],
        [ '-background', 'yellow' ],
        'CmdLine process parses arguments'
    );

    my $unknown = Tk86::CmdLine->new;
    $unknown->SetArguments ( '-unknown', 'value', '-title', 'Known' );
    is ( $unknown->cget ('-title'), 'Known', 'CmdLine parses known option after unknown option' );
    is_deeply (
        [ $unknown->GetArguments ],
        [ '-title', 'Known' ],
        'CmdLine omits unknown options from command list'
    );

    my $missing = Tk86::CmdLine->new;
    ok   ( !eval { $missing->SetArguments ('-title'); 1 }, 'CmdLine missing option argument dies' );
    like ( $@, qr/Usage:/, 'CmdLine missing argument error' );
}

# 4. CmdLine resources, file loading, and MainWindow application.
{
    my $cmd = Tk86::CmdLine->new;
    $cmd->SetArguments ( '-name', 'stage114apply', '-geometry', '320x180+15+25', '-bg', 'red',
        '-fg', 'blue' );

    is (
        ref(
            $cmd->SetResources (
                [ [ '*background', 'orange' ], '*foreground: purple', 'badline' ],
                'userDefault'
            )
        ),
        'Tk86::CmdLine',
        'CmdLine SetResources returns object'
    );
    is ( ref( $cmd->SetResources ( '*highlightColor: yellow', 'userDefault' ) ),
        'Tk86::CmdLine', 'CmdLine SetResources accepts scalar resource string' );

    my ( $fh, $file ) = tempfile ( SUFFIX => '.ad', UNLINK => 1 );
    print {$fh} "! comment line\n*background: white\n*foreground: \\\n  black\n\n";
    close($fh);
    is ( ref( $cmd->LoadResources ( -file => $file, -priority => 'startupFile' ) ),
        'Tk86::CmdLine', 'CmdLine LoadResources returns object' );
    is_deeply (
        $cmd->{resources}{startupFile},
        [ [ '*background', 'white' ], [ '*foreground', 'black' ] ],
        'CmdLine LoadResources parses comments and continuation lines'
    );

    my $result = $cmd->apply_to ($mw);
    is ( $result, undef, 'CmdLine apply_to returns undef' );
    my $command = $mw->command;
    is ( $command->[0], 'stage114-compat', 'CmdLine apply_to sets command program name' );
    ok ( ( grep { $_ eq '-geometry' } @{$command} ), 'CmdLine apply_to command keeps geometry' );
    ok (
        ( grep { $_ eq '-background' } @{$command} ),
        'CmdLine apply_to command keeps original args'
    );
    $mw->update;
    like ( $mw->geometry, qr/\A320x180\+15\+25\z/, 'CmdLine apply_to applies geometry' );
    is ( $mw->optionGet ( 'background', 'Background' ),
        'red', 'CmdLine apply_to interactive background option' );
    is ( $mw->optionGet ( 'foreground', 'Foreground' ),
        'blue', 'CmdLine apply_to interactive foreground option' );
    my $protocol = Tk86::invoke ( 'wm', 'protocol', $mw->PathName, 'WM_SAVE_YOURSELF' );
    ok ( defined($protocol) && length($protocol),
        'CmdLine apply_to installs WM_SAVE_YOURSELF protocol' );
    is ( $mw->apply_command_line, undef,
        'MainWindow apply_command_line delegates to CmdLine undef' );

    my $resource_cmd = Tk86::CmdLine->new;
    $resource_cmd->SetArguments ( '-name', 'stage114resource' );
    $resource_cmd->SetResources ( '*highlightColor: teal', 'userDefault' );
    my $applied = $resource_cmd->apply_to ($mw);
    is ( $applied, undef, 'CmdLine resource-only apply returns undef' );
    is ( $mw->optionGet ( 'highlightColor', 'HighlightColor' ),
        'teal', 'CmdLine resource-only apply registers option value' );
}

# 5. CmdLine LoadResources symbol/default path handling and early return contracts.
{
    my $cmd = Tk86::CmdLine->new;
    $cmd->SetArguments ( '-name', 'stage114load' );
    local $ENV{XFILESEARCHPATH}     = '';
    local $ENV{XUSERFILESEARCHPATH} = '';
    is ( ref( $cmd->LoadResources ),
        'Tk86::CmdLine', 'CmdLine LoadResources default environment returns object' );
    is (
        ref(
            $cmd->LoadResources (
                -file     => '/definitely/missing/app.ad',
                -priority => 'userDefault'
            )
        ),
        'Tk86::CmdLine',
        'CmdLine LoadResources missing file returns object'
    );
}

$mw->destroy;
done_testing ();
