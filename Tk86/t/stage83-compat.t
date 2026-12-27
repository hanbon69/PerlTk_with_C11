use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Stage83' );

# 1. ItemStyle configure return and query contracts.
{
    my $ref   = $mw->HList;
    my $style = $mw->ItemStyle ( 'text', -refwindow => $ref );
    isa_ok ( $style, 'Tk86::ItemStyle' );
    is     ( $style->type,                  'text',       'ItemStyle type query' );
    is     ( $style->widget,                $mw,          'ItemStyle widget query' );
    is     ( $style->cget ('-anchor'),      'w',          'ItemStyle anchor default' );
    is     ( $style->cget ('-bg'),          '#d9d9d9',    'ItemStyle bg alias default' );
    is     ( $style->cget ('-fg'),          'Black',      'ItemStyle fg alias default' );
    is     ( ref( $style->cget ('-font') ), 'Tk86::Font', 'ItemStyle font returns Font object' );
    my $row = $style->configure ('-anchor');
    is ( ref($row),         'ARRAY', 'ItemStyle configure single option arrayref' );
    is ( scalar( @{$row} ), 5,       'ItemStyle configure row five fields' );
    is_deeply ( [ $style->configure ('-anchor') ],
        $row, 'ItemStyle configure query list matches arrayref' );
    my $rows = scalar $style->configure;
    is ( ref($rows),         'ARRAY', 'ItemStyle configure all scalar arrayref' );
    is ( scalar( @{$rows} ), 16,      'ItemStyle configure all lists text option rows' );
    is ( $style->configure ( -anchor => 'e' ),
        undef, 'ItemStyle configure single setter returns undef' );
    is ( $style->cget ('-anchor'), 'e', 'ItemStyle configure single setter updates anchor' );
    is ( $style->configure ( -anchor => 'center', -padx => 7 ),
        undef, 'ItemStyle configure multi setter returns undef' );
    is ( $style->cget ('-anchor'), 'center', 'ItemStyle multi setter updates anchor' );
    is ( $style->cget ('-padx'),   7,        'ItemStyle multi setter updates padx' );
    is ( $style->configure ( -bg => '#111111', -fg => '#222222' ),
        undef, 'ItemStyle alias configure returns undef' );
    is ( $style->cget ('-background'), '#111111', 'ItemStyle bg alias updates background' );
    is ( $style->cget ('-foreground'), '#222222', 'ItemStyle fg alias updates foreground' );
    my $unknown = eval { $style->configure ('-nosuch'); 1 };
    ok   ( !$unknown, 'ItemStyle configure unknown option is rejected' );
    like ( $@, qr/unknown option/, 'ItemStyle unknown query error' );
    my $bad = eval { $style->configure ( -nosuch => 'x' ); 1 };
    ok   ( !$bad, 'ItemStyle configure bad setter option is rejected' );
    like ( $@, qr/Bad option/, 'ItemStyle bad setter option error' );
    my $odd = eval { $style->configure ( -anchor => 'w', -padx ); 1 };
    ok   ( !$odd, 'ItemStyle configure odd arguments are rejected' );
    like ( $@, qr/odd number of arguments/, 'ItemStyle odd argument error' );
    is   ( $style->delete, undef, 'ItemStyle delete returns undef' );
    my $deleted = eval { $style->cget ('-anchor'); 1 };
    ok   ( !$deleted, 'ItemStyle cget after delete is rejected' );
    like ( $@, qr/deleted/, 'ItemStyle cget deleted error' );
    my $deleted_cfg = eval { $style->configure ( -anchor => 'w' ); 1 };
    ok   ( !$deleted_cfg, 'ItemStyle configure after delete is rejected' );
    like ( $@, qr/deleted/, 'ItemStyle configure deleted error' );
    is   ( $style->delete, undef, 'ItemStyle delete is idempotent' );
    $ref->destroy;
}

# 2. FloatEntry value, invoke, configure, post, and manager contracts.
{
    my $entry = $mw->FloatEntry ( -width => 12 );
    $entry->pack;
    $mw->update;
    is ( $entry->value,              '',         'FloatEntry empty value query' );
    is ( $entry->value ('floating'), undef,      'FloatEntry value setter returns undef' );
    is ( $entry->value,              'floating', 'FloatEntry value getter reads text' );
    is ( $entry->get,                'floating', 'FloatEntry entry text updated' );
    is ( $entry->value ('second'),   undef,      'FloatEntry second value setter returns undef' );
    is ( $entry->get,                'second',   'FloatEntry second value updated' );

    my $callback_result = 'not-called';
    my @callback_args;
    $entry->configure (
        -command => sub {
            @callback_args   = @_;
            $callback_result = 'callback-return';
            return 'callback-return';
        }
    );
    is ( $entry->invoke,    'callback-return', 'FloatEntry invoke returns callback result' );
    is ( $callback_args[0], $entry,            'FloatEntry invoke callback receives widget' );
    is ( $callback_args[1], 'second',          'FloatEntry invoke callback receives value' );
    is ( $entry->value ('invoke me'), undef,   'FloatEntry value setter before invoke' );
    is ( $entry->invoke,    'callback-return', 'FloatEntry invoke callback result repeats' );
    is ( $callback_args[1], 'invoke me',       'FloatEntry invoke callback value updates' );

    my $array_result;
    {

        package Local::Stage83FloatTarget;
        sub new { return bless {}, shift }

        sub set_value {
            my ( $self, $entry, $value ) = @_;
            $array_result = "array:$value";
            return $array_result;
        }
    }
    my $target = Local::Stage83FloatTarget->new;
    $entry->configure ( -command => [ $target => 'set_value' ] );
    $entry->value     ('array value');
    is ( $entry->invoke, 'array:array value', 'FloatEntry array callback return propagates' );
    is ( $array_result,  'array:array value', 'FloatEntry array callback records result' );

    my $value_ret = $entry->configure ( -value => 'configured' );
    is ( ref($value_ret),         'ARRAY', 'FloatEntry configure value setter returns arrayref' );
    is ( scalar( @{$value_ret} ), 0,       'FloatEntry configure value setter arrayref is empty' );
    is ( $entry->get,             'configured', 'FloatEntry configure value updates entry' );
    is ( $entry->value,           'configured', 'FloatEntry value sees configured text' );
    my $high_ret = $entry->configure ( -highlightthickness => 2 );
    is ( ref($high_ret), 'ARRAY',   'FloatEntry configure highlight setter returns arrayref' );
    is ( scalar( @{$high_ret} ), 0, 'FloatEntry configure highlight arrayref is empty' );
    is ( $entry->cget ('-highlightthickness'), 2, 'FloatEntry highlight reconfigures' );
    my $row = $entry->configure ('-value');
    is ( ref($row),         'ARRAY',      'FloatEntry configure query returns arrayref' );
    is ( scalar( @{$row} ), 5,            'FloatEntry configure row has five fields' );
    is ( $row->[0],         '-value',     'FloatEntry configure row option' );
    is ( $row->[1],         'value',      'FloatEntry configure row database' );
    is ( $row->[2],         'Value',      'FloatEntry configure row class' );
    is ( $row->[3],         undef,        'FloatEntry configure row default' );
    is ( $row->[4],         'configured', 'FloatEntry configure row current' );

    is ( $entry->post ( 10, 10, 100, 24 ), undef,   'FloatEntry post returns undef' );
    is ( $entry->manager,                  'place', 'FloatEntry post uses place manager' );
    is ( $entry->unpost,                   undef,   'FloatEntry unpost returns undef' );
    is ( $entry->manager,                  undef,   'FloatEntry unpost clears manager' );
    is ( $entry->unpost,                   undef,   'FloatEntry second unpost returns undef' );
    is ( $entry->manager,                  undef,   'FloatEntry unpost is idempotent' );
    $entry->value ('select me');
    is ( $entry->FocusIn,     undef,       'FloatEntry FocusIn returns undef' );
    is ( $entry->getSelected, 'select me', 'FloatEntry FocusIn selects the value' );
    $entry->destroy;
}

# 3. Balloon attach, option, status, subclient, and button contracts.
{
    my $balloon = $mw->Balloon ( -initwait => 0 );
    my $client  = $mw->Label   ( -text => 'stage83 client' );
    $client->pack;
    $mw->update;

    my $cfg = $balloon->configure ( -state => 'both' );
    is ( ref($cfg),         'ARRAY', 'Balloon configure setter returns arrayref' );
    is ( scalar( @{$cfg} ), 0,       'Balloon configure setter arrayref is empty' );
    my $cfg2 = $balloon->configure ( -initwait => 2 );
    is ( ref($cfg2),         'ARRAY',     'Balloon configure second setter returns arrayref' );
    is ( scalar( @{$cfg2} ), 0,           'Balloon configure second arrayref is empty' );
    is ( $balloon->cget ('-initwait'), 2, 'Balloon configure updates initwait' );
    my $state_row = $balloon->configure ('-state');
    is ( ref($state_row),         'ARRAY', 'Balloon configure query returns arrayref' );
    is ( scalar( @{$state_row} ), 5,       'Balloon configure row has five fields' );
    is ( $state_row->[4],         'both',  'Balloon configure row current state' );

    is ( $balloon->attach ( $client, -msg => 'hello' ), 1, 'Balloon attach returns 1' );
    is ( $balloon->GetOption ( '-balloonmsg', $client ),
        'hello', 'Balloon attach stores balloon message' );
    is ( $balloon->GetOption ( '-statusmsg', $client ),
        'hello', 'Balloon attach stores status message' );
    is ( $balloon->GetOption ('-nosuch'), undef, 'Balloon GetOption unknown option returns undef' );
    my $attached = $balloon->attach (
        $client,
        -balloonmsg => 'bmsg',
        -statusmsg  => 'smsg',
    );
    is ( $attached, 1, 'Balloon second attach returns 1' );
    is ( $balloon->GetOption ( '-balloonmsg', $client ),
        'bmsg', 'Balloon second attach preserves balloon message' );

    is ( $balloon->Subclient ('alpha'), 'alpha', 'Balloon Subclient setter returns value' );
    is ( $balloon->{subclient},         'alpha', 'Balloon Subclient stores field' );
    ok ( !defined $balloon->Subclient,   'Balloon Subclient getter clears and returns undef' );
    ok ( !defined $balloon->{subclient}, 'Balloon Subclient getter clears field' );

    is ( $balloon->SetStatus ('ignored'), '',    'Balloon SetStatus returns empty string' );
    is ( $balloon->ClearStatus,           '',    'Balloon ClearStatus returns empty string' );
    is ( $balloon->ButtonDown,            '',    'Balloon ButtonDown returns empty string' );
    is ( $balloon->Deactivate,            undef, 'Balloon Deactivate returns undef' );
    ok ( !defined $balloon->{_client},   'Balloon Deactivate clears client' );
    ok ( !defined $balloon->{subclient}, 'Balloon Deactivate clears subclient' );

    my $detached = $balloon->detach ($client);
    is ( ref($detached), 'HASH', 'Balloon detach returns removed client hashref' );
    ok ( !exists $balloon->{_clients}{$client}, 'Balloon detach removes client' );
    is ( $balloon->detach ($client), undef, 'Balloon second detach returns undef' );

    my $button_balloon = $mw->Balloon ( -initwait => 0 );
    is ( $button_balloon->ButtonUp,     1, 'Balloon instance ButtonUp returns 1' );
    is ( $button_balloon->{_button_up}, 1, 'Balloon instance ButtonUp records release' );
    is ( $button_balloon->Motion ( $mw, $client->rootx + 2, $client->rooty + 2 ),
        '', 'Balloon instance Motion returns empty string' );
    my $class_balloon = $mw->Balloon ( -initwait => 0 );
    is ( Tk86::Balloon->ButtonUp,   1,  'Balloon class ButtonUp returns 1' );
    is ( Tk86::Balloon->ButtonDown, '', 'Balloon class ButtonDown returns empty string' );
    is ( Tk86::Balloon->Motion ( $mw, 1, 1, 0 ), '', 'Balloon class Motion returns empty string' );
    $button_balloon->destroy;
    $class_balloon->destroy;
    $balloon->destroy;
}

# 4. BrowseEntry choices, state, configure, popup, and selection contracts.
{
    my $text = '';
    my $be   = $mw->BrowseEntry (
        -choices      => [ 'alpha', 'beta', 'gamma' ],
        -textvariable => \$text,
    );
    $be->pack;
    $mw->update;
    my $list = $be->choices;
    is ( ref($list), 'ARRAY', 'BrowseEntry choices getter scalar returns arrayref' );
    is_deeply (
        $list,
        [ 'alpha', 'beta', 'gamma' ],
        'BrowseEntry choices getter returns current choices'
    );
    my @choices = $be->choices;
    is        ( scalar(@choices), 3, 'BrowseEntry choices getter list returns choices' );
    is_deeply ( \@choices, $list, 'BrowseEntry choices list matches scalar arrayref' );

    $text = '';
    is ( $be->choices ( [ 'x', 'y' ] ),
        'x', 'BrowseEntry choices setter returns current variable value' );
    is ( $text, 'x', 'BrowseEntry choices setter updates textvariable' );
    is ( $be->choices ( [ 'y', 'x' ] ),
        'x', 'BrowseEntry choices setter preserves existing valid variable' );
    my $new_list = $be->choices;
    is_deeply ( $new_list, [ 'y', 'x' ], 'BrowseEntry choices setter replaces list contents' );

    is ( $be->insert ( 'end', 'z' ), undef, 'BrowseEntry insert returns undef' );
    is ( $be->size,                  3,     'BrowseEntry insert adds a choice' );
    is ( $be->delete ('end'),        undef, 'BrowseEntry delete returns undef' );
    is ( $be->size,                  2,     'BrowseEntry delete removes a choice' );

    my $limit = $be->limitheight (2);
    is ( ref($limit),                'ARRAY', 'BrowseEntry limitheight returns arrayref' );
    is ( scalar( @{$limit} ),        0,       'BrowseEntry limitheight arrayref is empty' );
    is ( $be->cget ('-listheight'),  2,       'BrowseEntry limitheight updates listheight' );
    is ( $be->shrinkwrap (30),       undef,   'BrowseEntry shrinkwrap returns undef' );
    is ( $be->cget ('-width'),       30,      'BrowseEntry shrinkwrap updates width' );
    is ( $be->updateListWidth ('a'), '', 'BrowseEntry updateListWidth short returns empty string' );
    my $wide = $be->updateListWidth ('longlonglonglonglong');
    is ( ref($wide),         'ARRAY', 'BrowseEntry updateListWidth long returns arrayref' );
    is ( scalar( @{$wide} ), 0,       'BrowseEntry updateListWidth long arrayref is empty' );

    is ( $be->state ('disabled'), '',         'BrowseEntry state setter returns empty string' );
    is ( $be->state,              'disabled', 'BrowseEntry state getter reads setter value' );
    is ( $be->cget ('-state'),    'disabled', 'BrowseEntry state cget follows setter' );
    is ( $be->state ('normal'),   '',         'BrowseEntry state restore returns empty string' );
    is_deeply ( $be->configure ( -state => 'readonly' ),
        [], 'BrowseEntry configure setter returns empty arrayref' );
    is ( $be->cget ('-state'), 'readonly', 'BrowseEntry configure updates state' );
    my $state_row = $be->configure ('-state');
    is ( ref($state_row),           'ARRAY',    'BrowseEntry configure query returns arrayref' );
    is ( scalar( @{$state_row} ),   5,          'BrowseEntry configure row five fields' );
    is ( $state_row->[4],           'readonly', 'BrowseEntry configure row reads state' );
    is ( ref( ( $be->configure ) ), 'ARRAY', 'BrowseEntry configure all scalar returns arrayref' );
    is_deeply ( $be->configure ( -state => 'normal' ),
        [], 'BrowseEntry configure restore returns empty arrayref' );

    is ( $be->cget ('-nosuch'), undef, 'BrowseEntry cget unknown option returns undef' );

    is ( $be->PopupChoices, undef, 'BrowseEntry PopupChoices returns undef' );
    is ( $be->{_popped},    1,     'BrowseEntry PopupChoices sets popped flag' );
    is ( $be->{_BE_popped}, 1,     'BrowseEntry PopupChoices sets legacy popped flag' );
    is ( $be->Popdown,      0,     'BrowseEntry Popdown returns 0' );
    is ( $be->{_popped},    0,     'BrowseEntry Popdown clears popped flag' );
    is ( $be->{_BE_popped}, 0,     'BrowseEntry Popdown clears legacy popped flag' );
    is ( $be->Popdown,      0,     'BrowseEntry second Popdown returns 0' );

    is ( $be->BtnDown,   1, 'BrowseEntry BtnDown returns 1 when opening' );
    is ( $be->{_popped}, 1, 'BrowseEntry BtnDown opens popup' );
    is ( $be->BtnDown,   0, 'BrowseEntry BtnDown returns 0 when closing' );
    is ( $be->{_popped}, 0, 'BrowseEntry BtnDown closes popup' );
    $be->configure ( -state => 'disabled' );
    is ( $be->BtnDown,   undef, 'BrowseEntry disabled BtnDown returns undef' );
    is ( $be->{_popped}, 0,     'BrowseEntry disabled BtnDown leaves popup closed' );
    $be->configure ( -state => 'normal' );

    is ( $be->ButtonHack, '',    'BrowseEntry ButtonHack returns empty string' );
    is ( $be->space,      undef, 'BrowseEntry space returns undef' );
    is ( $be->{_popped},  1,     'BrowseEntry space opens popup' );
    is ( $be->Popdown,    0,     'BrowseEntry Popdown after space returns 0' );
    is ( $be->BtnDown,    1,     'BrowseEntry BtnDown before LbClose returns 1' );
    is ( $be->LbClose,    0,     'BrowseEntry LbClose returns 0' );
    is ( $be->{_popped},  0,     'BrowseEntry LbClose closes popup' );

    $be->choices ( [ 'one', 'two', 'three' ] );
    $be->{_listbox}->selectionClear ( 0, 'end' );
    $be->{_listbox}->selectionSet   (1);
    is ( $be->LbIndex,             1, 'BrowseEntry LbIndex reports selected index' );
    is ( $be->LbIndex ('emptyOK'), 1, 'BrowseEntry LbIndex emptyOK reads selection' );
    is ( $be->LbCopySelection,     0, 'BrowseEntry LbCopySelection returns Popdown result' );
    is ( $be->Subwidget ('entry')->get, 'two',
        'BrowseEntry LbCopySelection copies selected value' );

    $be->BtnDown;
    $be->{_listbox}->selectionClear ( 0, 'end' );
    $be->{_listbox}->selectionSet   (0);
    my ( @browse_calls, @browse2_calls );
    $be->configure (
        -browsecmd  => sub { push @browse_calls,  $_[1];            return 'browse-result' },
        -browse2cmd => sub { push @browse2_calls, [ $_[1], $_[2] ]; return 'browse2-result' },
    );
    my $chosen = $be->LbChoose ( 0, 0 );
    is ( $chosen, 'browse2-result', 'BrowseEntry coordinate LbChoose returns browse2cmd result' );
    is ( $be->Subwidget ('entry')->get,
        'one', 'BrowseEntry coordinate LbChoose copies selected value' );
    is_deeply ( \@browse_calls, ['one'],
        'BrowseEntry coordinate LbChoose invokes browsecmd with value' );
    is_deeply (
        \@browse2_calls,
        [ [ 0, undef ] ],
        'BrowseEntry coordinate LbChoose invokes browse2cmd with index'
    );
    is ( $be->LbChoose ( -1, -1 ),
        0, 'BrowseEntry coordinate LbChoose outside closes with Popdown result' );

    is ( $be->LbChoose (1), 'two', 'BrowseEntry index LbChoose extension returns selected value' );
    is ( $be->Subwidget ('entry')->get,
        'two', 'BrowseEntry index LbChoose extension updates entry' );
    $be->destroy;
}

$mw->destroy;
done_testing ();
