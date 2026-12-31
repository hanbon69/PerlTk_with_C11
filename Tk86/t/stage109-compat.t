use v5.44;
use Test::More;
use Scalar::Util qw(refaddr);
use Tk86::MainWindow;
use Tk86                  ();
use Tk86::Callback        ();
use Tk86::Reindex         ();
use Tk86::ReindexedText   ();
use Tk86::ReindexedROText ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 stage109' );

sub raw_index {
    my ( $widget, $name ) = @_;
    return Tk86::invoke ( $widget->PathName, 'index', $name );
}

sub raw_get {
    my ( $widget, @args ) = @_;
    return Tk86::invoke ( $widget->PathName, 'get', @args );
}

sub raw_ranges {
    my ( $widget, $tag ) = @_;
    return Tk86::invoke ( $widget->PathName, 'tag', 'ranges', $tag );
}

{

    package Local::Stage109Base;

    sub ping {
        my ( $self, @args ) = @_;
        return join( ':', 'base', @args );
    }
}

{

    package Local::Stage109Reindexed;
    use parent 'Tk86::Reindex';
    use Tk86::Reindex 'Local::Stage109Base';

    sub ping {
        my ( $self, @args ) = @_;
        return $self->_callbase ( 'ping', @args );
    }
}

{

    package Local::Stage109NoBase;
    use parent 'Tk86::Reindex';
    use Tk86::Reindex;
}

{

    package Local::Stage109Converter;

    sub new {
        return bless { log => [] }, shift;
    }

    sub convert {
        my ( $self, $extra, @indices ) = @_;
        push @{ $self->{log} }, [ $extra, @indices ];
        return map {
            my $value = $_;
            $value =~ s/\A(\d+)(?=\.)/ $1 + 1 /e if defined($value);
            $value;
        } @indices;
    }
}

# 1. Reindex option parsing, import metadata, and base method dispatch.
{
    is ( Tk86::Reindex::_count_options ( '-count', '2', '-x' ),
        3, 'Reindex _count_options consumes -count argument' );
    is ( Tk86::Reindex::_count_options ( '--', '-count', '2' ),
        1, 'Reindex _count_options stops at double dash terminator' );
    is ( Tk86::Reindex::_count_options ( '-command', 'script', '--', '1.0' ),
        3, 'Reindex _count_options consumes -command then stops at double dash' );
    is_deeply (
        Tk86::Reindex::_find_dump_index ( '--', '1.0', '2.0' ),
        [ 1, 2 ],
        'Reindex dump index positions after option terminator'
    );
    is_deeply (
        Tk86::Reindex::_find_search_index ( '-regexp', '--', 'x', '1.0' ),
        [ 3, 4 ],
        'Reindex search positions after option terminator'
    );
    is_deeply ( Tk86::Reindex::_find_tag_index ('names'), [1],      'Reindex tag names index' );
    is_deeply ( Tk86::Reindex::_find_tag_index ('add'),   [ 2, 3 ], 'Reindex tag add indices' );
    is_deeply ( Tk86::Reindex::_find_tag_index ('ranges'),
        [-1], 'Reindex tag ranges return-index marker' );
    is_deeply ( Tk86::Reindex::_find_mark_index ('set'),  [2], 'Reindex mark set index' );
    is_deeply ( Tk86::Reindex::_find_mark_index ('next'), [1], 'Reindex mark next index' );

    my $object = bless {}, 'Local::Stage109Reindexed';
    is ( $object->_reindexbase, 'Local::Stage109Base',
        'Reindex _reindexbase compatibility accessor' );
    is ( $object->_tk86_reindexbase, 'Local::Stage109Base', 'Reindex _tk86_reindexbase accessor' );
    is ( $object->ping ( 'a', 'b' ),
        'base:a:b', 'Reindex _callbase dispatches to imported base class' );
    ok (
        !eval { $object->_callbase ('missing'); 1 },
        'Reindex _callbase croaks for missing base method'
    );
    like ( $@, qr/Can't locate object method "missing"/, 'Reindex _callbase missing-method error' );

    my $no_base = bless {}, 'Local::Stage109NoBase';
    is ( $no_base->_reindexbase,      undef, 'Reindex import stores undef base accessor' );
    is ( $no_base->_tk86_reindexbase, undef, 'Reindex import stores undef Tk86 base accessor' );
    ok ( !eval { $no_base->_callbase ('ping'); 1 }, 'Reindex _callbase rejects unconfigured base' );
    like ( $@, qr/base class is not configured/, 'Reindex unconfigured base error' );
}

# 2. Default reindex translation and linestart updates.
{
    my $text = $mw->ReindexedText ( -linestart => 10 );
    is_deeply (
        [ $text->to_index ( '10.0', '12.5', 'end', '@2,0', '3.0 lineend' ) ],
        [ '21.0', '23.5', 'end', '@2,0', '14.0 lineend' ],
        'ReindexedText to_index translates line prefixes and preserves other indexes'
    );
    is_deeply (
        [ $text->from_index ( '21.0', '23.5', 'end' ) ],
        [ '10.0', '12.5', 'end' ],
        'ReindexedText from_index subtracts line offset'
    );
    is_deeply ( [ $text->to_index ('-1.0') ],
        ['-1.0'], 'ReindexedText to_index leaves negative line indexes unchanged' );
    is ( $text->cget ('-linestart'), 10, 'ReindexedText linestart constructor value' );
    $text->configure ( -linestart => 0 );
    is_deeply (
        [ $text->to_index ( '0.0', '2.0' ) ],
        [ '1.0', '3.0' ],
        'ReindexedText to_index follows updated linestart'
    );
    is_deeply (
        [ $text->from_index ( '1.0', '3.0' ) ],
        [ '0.0', '2.0' ],
        'ReindexedText from_index follows updated linestart'
    );
    $text->destroy;

    my $plain = $mw->ReindexedText ( -linestart => 0 );
    $plain->insert ( '0.0', "alpha\nbeta\ngamma\n" );
    is ( raw_get ( $plain, '1.0', 'end-1c' ),
        "alpha\nbeta\ngamma\n", 'ReindexedText default callback stores native text' );
    is ( $plain->get ( '0.0', '0.0 lineend' ),
        'alpha', 'ReindexedText default get translates user range' );
    $plain->markSet ( 'stage109_mark', '1.0' );
    is ( raw_index ( $plain, 'stage109_mark' ),
        '2.0', 'ReindexedText default markSet translates index to native line' );
    is ( $plain->index ('stage109_mark'),
        '1.0', 'ReindexedText default index translates mark result to user line' );
    $plain->tagAdd ( 'stage109_tag', '0.0', '1.0' );
    is ( raw_ranges ( $plain, 'stage109_tag' ),
        '1.0 2.0', 'ReindexedText default tagAdd translates range to native lines' );
    is_deeply (
        [ Tk86::splitList ( $plain->tagRanges ('stage109_tag') ) ],
        [ '0.0', '1.0' ],
        'ReindexedText default tagRanges returns user lines'
    );
    is ( $plain->search ( 'beta', '0.0' ),
        '2.0', 'ReindexedText default search keeps Tk 8.4 native result index' );
    my @dump = $plain->dump ( '0.1', '0.4' );
    is_deeply (
        \@dump,
        [ 'text', 'lph', '1.1' ],
        'ReindexedText default dump translates range indices'
    );
    $plain->destroy;
}

# 3. Custom callback invocation forms and explicit undef semantics.
{
    my @to_log;
    my @from_log;
    my $to_cb = sub {
        my @indices = @_;
        push @to_log, [@indices];
        return map {
            my $value = $_;
            $value =~ s/\A(\d+)(?=\.)/ $1 + 1 /e if defined($value);
            $value;
        } @indices;
    };
    my $from_cb = sub {
        my @indices = @_;
        push @from_log, [@indices];
        return map {
            my $value = $_;
            $value =~ s/\A(\d+)(?=\.)/ $1 - 1 /e if defined($value);
            $value;
        } @indices;
    };

    my $text = $mw->ReindexedText ( -linestart => 0 );
    $text->insert    ( '0.0', "aa\nbb\ncc\n" );
    $text->configure ( -toindexcmd => $to_cb, -fromindexcmd => $from_cb );

    is ( $text->get ( '0.0', '1.0' ),
        "aa\n", 'ReindexedText plain CODE to callback translates multi-index arguments' );
    is_deeply (
        \@to_log,
        [ [ '0.0', '1.0' ] ],
        'ReindexedText plain CODE to callback receives indexes without widget'
    );
    is_deeply ( \@from_log, [], 'ReindexedText get does not call from callback' );

    @to_log   = ();
    @from_log = ();
    is ( $text->index ('1.0'), '1.0',
        'ReindexedText plain CODE callbacks round-trip index result' );
    is_deeply ( \@to_log,   [ ['1.0'] ], 'ReindexedText index to callback arguments' );
    is_deeply ( \@from_log, [ ['2.0'] ], 'ReindexedText index from callback arguments' );

    @to_log   = ();
    @from_log = ();
    is ( $text->compare ( '0.0', '<', '1.0' ),
        1, 'ReindexedText compare translates both index operands' );
    is_deeply (
        \@to_log,
        [ [ '0.0', '1.0' ] ],
        'ReindexedText compare to callback receives only index operands'
    );

    @to_log   = ();
    @from_log = ();
    is ( $text->mark ( 'set', 'm_stage109', '1.0' ),
        undef, 'ReindexedText mark set returns undef through custom callback' );
    is ( raw_index ( $text, 'm_stage109' ),
        '2.0', 'ReindexedText mark set callback translates mark index' );
    is_deeply ( \@to_log, [ ['1.0'] ], 'ReindexedText mark to callback arguments' );

    @to_log   = ();
    @from_log = ();
    $text->tag ( 'add', 'custom_tag', '0.0', '1.0' );
    is ( raw_ranges ( $text, 'custom_tag' ),
        '1.0 2.0', 'ReindexedText tag add also invokes custom callbacks' );
    is_deeply (
        \@to_log,
        [ [ '0.0', '1.0' ] ],
        'ReindexedText tag add callback receives range indexes'
    );

    @to_log   = ();
    @from_log = ();
    my @ranges = Tk86::splitList ( $text->tag ( 'ranges', 'custom_tag' ) );
    is_deeply (
        \@ranges,
        [ '0.0', '1.0' ],
        'ReindexedText tag ranges custom from callback returns user range'
    );
    is_deeply ( \@to_log, [], 'ReindexedText tag ranges does not invoke to callback' );
    is_deeply (
        \@from_log,
        [ [ '1.0', '2.0' ] ],
        'ReindexedText tag ranges from callback receives native range'
    );

    @to_log   = ();
    @from_log = ();
    is ( $text->tagNextrange ( 'custom_tag', '0.0', 'end' ),
        '1.0', 'ReindexedText tagNextrange keeps Tk 8.4 native result index' );
    is_deeply (
        \@to_log,
        [ [ '0.0', 'end' ] ],
        'ReindexedText tagNextrange translates range boundary arguments'
    );
    is_deeply ( \@from_log, [],
        'ReindexedText tagNextrange does not invoke from callback for result' );

    @to_log   = ();
    @from_log = ();
    $text->delete ( '0.0', '0.1' );
    is ( raw_get ( $text, '1.0', '1.0 lineend' ),
        'a', 'ReindexedText delete uses translated native indexes' );
    is_deeply (
        \@to_log,
        [ [ '0.0', '0.1' ] ],
        'ReindexedText delete callback receives user indexes'
    );
    $text->destroy;
}

# 4. Array, object, Callback, and string callback forms.
{
    my @code_log;
    my $array_code = $mw->ReindexedText (
        -linestart  => 0,
        -toindexcmd => [
            sub {
                my ( $extra1, $extra2, @indices ) = @_;
                push @code_log, [ $extra1, $extra2, @indices ];
                return map {
                    my $value = $_;
                    $value =~ s/\A(\d+)(?=\.)/ $1 + 1 /e if defined($value);
                    $value;
                } @indices;
            },
            'EX1',
            'EX2',
        ],
    );
    $array_code->insert ( '0.0', "code\n" );
    is ( raw_get ( $array_code, '1.0', '1.0 lineend' ),
        'code', 'ReindexedText array CODE callback translates insertion' );
    is_deeply (
        \@code_log,
        [ [ 'EX1', 'EX2', '0.0' ] ],
        'ReindexedText array CODE callback receives extra args then indexes without widget'
    );
    $array_code->destroy;

    my $converter    = Local::Stage109Converter->new;
    my $array_object = $mw->ReindexedText (
        -linestart  => 0,
        -toindexcmd => [ $converter, 'convert', 'OBJEX' ],
    );
    $array_object->insert ( '0.0', "obj\n" );
    is ( raw_get ( $array_object, '1.0', '1.0 lineend' ),
        'obj', 'ReindexedText object-method callback translates insertion' );
    is_deeply (
        $converter->{log},
        [ [ 'OBJEX', '0.0' ] ],
        'ReindexedText object-method callback arguments omit widget'
    );
    $array_object->configure ( -toindexcmd => [ 'convert', $converter, 'METHODEX' ] );
    $array_object->index     ('0.0');
    is_deeply (
        $converter->{log}[1],
        [ 'METHODEX', '0.0' ],
        'ReindexedText method-first object callback arguments omit widget'
    );
    $array_object->destroy;

    my @callback_log;
    my $wrapped = Tk86::Callback->new (
        sub {
            my ( $prefix, @indices ) = @_;
            push @callback_log, [ $prefix, @indices ];
            return map {
                my $value = $_;
                $value =~ s/\A(\d+)(?=\.)/ $1 + 1 /e if defined($value);
                $value;
            } @indices;
        },
        'PREFIX',
    );
    my $callback_text = $mw->ReindexedText (
        -linestart  => 0,
        -toindexcmd => $wrapped,
    );
    $callback_text->insert ( '0.0', "wrapped\n" );
    is (
        refaddr ( $callback_text->cget ('-toindexcmd') ),
        refaddr ($wrapped),
        'ReindexedText callback object round-trips through cget'
    );
    is ( raw_get ( $callback_text, '1.0', '1.0 lineend' ),
        'wrapped', 'ReindexedText Callback object translates insertion' );
    is_deeply (
        \@callback_log,
        [ [ 'PREFIX', '0.0' ] ],
        'ReindexedText Callback object receives stored prefix and indexes only'
    );
    $callback_text->destroy;

    my $string_text = $mw->ReindexedText (
        -linestart  => 0,
        -toindexcmd => 'to_index',
    );
    $string_text->insert ( '0.0', "string\n" );
    is ( raw_get ( $string_text, '1.0', '1.0 lineend' ),
        'string', 'ReindexedText string callback dispatches to widget method' );
    is ( $string_text->index ('0.0'),
        '0.0', 'ReindexedText string callback round-trips index through widget method' );
    is ( $string_text->cget ('-toindexcmd'),
        'to_index', 'ReindexedText string callback round-trips through cget' );
    $string_text->destroy;

    my $bad_string = $mw->ReindexedText (
        -linestart  => 0,
        -toindexcmd => 'stage109_missing_callback_method',
    );
    ok ( !eval { $bad_string->index ('0.0'); 1 },
        'ReindexedText unknown string callback method errors' );
}

# 5. Explicit undef callbacks and callback toggling.
{
    my $undef_to = $mw->ReindexedText (
        -linestart  => 0,
        -toindexcmd => undef,
    );
    ok ( !defined $undef_to->cget ('-toindexcmd'),
        'ReindexedText explicit undef to callback cget' );
    ok ( !eval { $undef_to->index ('0.0'); 1 },
        'ReindexedText explicit undef to callback disables translation' );
    like ( $@, qr/bad text index/, 'ReindexedText explicit undef to callback error' );
    ok ( !eval { $undef_to->get ( '0.0', '1.0' ); 1 },
        'ReindexedText explicit undef to callback affects multi-index method' );
    $undef_to->destroy;

    my $undef_from = $mw->ReindexedText (
        -linestart    => 0,
        -fromindexcmd => undef,
    );
    $undef_from->insert ( '0.0', "value\n" );
    is ( $undef_from->cget ('-fromindexcmd'),
        undef, 'ReindexedText explicit undef from callback cget' );
    is ( $undef_from->index ('0.0'),
        undef, 'ReindexedText explicit undef from callback returns undef index in scalar' );
    my @empty = $undef_from->index ('0.0');
    is ( scalar(@empty), 0, 'ReindexedText explicit undef from callback returns empty list' );
    $undef_from->destroy;

    my @toggle_log;
    my $toggle = $mw->ReindexedText ( -linestart => 0 );
    $toggle->insert    ( '0.0', "toggle\n" );
    $toggle->configure ( -toindexcmd => undef );
    ok ( !eval { $toggle->index ('0.0'); 1 },
        'ReindexedText configure explicit undef disables to callback' );
    my $disabled_to = $toggle->configure ('-toindexcmd');
    is ( $disabled_to->[4], undef, 'ReindexedText disabled to callback row current undef' );
    $toggle->configure (
        -toindexcmd => sub {
            my @indices = @_;
            push @toggle_log, [@indices];
            return map {
                my $value = $_;
                $value =~ s/\A(\d+)(?=\.)/ $1 + 1 /e if defined($value);
                $value;
            } @indices;
        },
    );
    is ( $toggle->index ('0.0'),
        '0.0', 'ReindexedText configure restores callback after explicit undef' );
    is_deeply (
        \@toggle_log,
        [ ['0.0'] ],
        'ReindexedText restored callback receives indexes without widget'
    );

    my $configured_undef = $mw->ReindexedText ( -linestart => 0 );
    $configured_undef->insert    ( '0.0', "cfg\n" );
    $configured_undef->configure ( -fromindexcmd => undef );
    is ( $configured_undef->index ('0.0'),
        undef, 'ReindexedText configure explicit undef from callback returns undef' );
    $configured_undef->destroy;
    $toggle->destroy;
}

# 6. ReindexedROText preserves callback conventions.
{
    my @ro_log;
    my $ro_to = sub {
        my @indices = @_;
        push @ro_log, [ 'to', @indices ];
        return map {
            my $value = $_;
            $value =~ s/\A(\d+)(?=\.)/ $1 + 1 /e if defined($value);
            $value;
        } @indices;
    };
    my $ro_from = sub {
        my @indices = @_;
        push @ro_log, [ 'from', @indices ];
        return map {
            my $value = $_;
            $value =~ s/\A(\d+)(?=\.)/ $1 - 1 /e if defined($value);
            $value;
        } @indices;
    };
    my $ro = $mw->ReindexedROText (
        -linestart    => 0,
        -state        => 'normal',
        -toindexcmd   => $ro_to,
        -fromindexcmd => $ro_from,
    );
    $ro->insert ( '0.0', "readonly\n" );
    is ( raw_get ( $ro, '1.0', '1.0 lineend' ),
        'readonly', 'ReindexedROText custom callbacks translate editable insertion' );
    is_deeply (
        \@ro_log,
        [ [ 'to', '0.0' ] ],
        'ReindexedROText to callback receives indexes without widget'
    );
    @ro_log = ();
    is ( $ro->index ('0.0'), '0.0', 'ReindexedROText custom callbacks round-trip index' );
    is_deeply (
        \@ro_log,
        [ [ 'to', '0.0' ], [ 'from', '1.0' ] ],
        'ReindexedROText callbacks receive only indexes in both directions'
    );
    is ( $ro->clipEvents, 'Copy', 'ReindexedROText clipEvents remains Copy-only' );
    $ro->destroy;

    my $no_callback = $mw->ReindexedROText ( -toindexcmd => undef );
    ok ( !eval { $no_callback->index ('0.0'); 1 },
        'ReindexedROText explicit undef to callback disables translation' );
    $no_callback->destroy;

    my $default_ro = $mw->ReindexedROText;
    is ( $default_ro->cget ('-state'),
        'disabled', 'ReindexedROText default state remains disabled' );
    is ( $default_ro->cget ('-linestart'), 0, 'ReindexedROText default linestart remains zero' );
    $default_ro->destroy;
}

$mw->destroy;
done_testing ();
