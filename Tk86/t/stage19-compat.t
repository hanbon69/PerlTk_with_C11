use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86                  ();
use Tk86::ReindexedText   ();
use Tk86::ReindexedROText ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

sub raw_index {
    my ( $widget, $mark ) = @_;
    return Tk86::invoke ( $widget->PathName, 'index', $mark );
}

# 1. ReindexedText direct index-translating methods and alias forwarding.
{
    my $text = $mw->ReindexedText ( -linestart => 0 );
    $text->pack;
    $mw->update;
    $text->insert ( 'end', "alpha\nbeta\ngamma\n" );
    is (
        Tk86::invoke ( $text->PathName, 'get', '1.0', 'end-1c' ),
        "alpha\nbeta\ngamma\n",
        'ReindexedText stores native text'
    );

    $text->mark ( 'set', 'm', '1.0' );
    is ( raw_index ( $text, 'm' ),
        '2.0', 'ReindexedText mark method translates user index to native' );
    is ( $text->index ('m'), '1.0', 'ReindexedText index translates mark back to user line' );

    $text->markSet ( 'm2', '1.0' );
    is ( raw_index ( $text, 'm2' ),
        '2.0', 'ReindexedText markSet alias forwards through mark translation' );
    is ( $text->index ('m2'), '1.0', 'ReindexedText markSet alias exposes translated mark index' );

    $text->tag ( 'add', 'via_tag', '1.0', '1.2' );
    is (
        Tk86::invoke ( $text->PathName, 'tag', 'ranges', 'via_tag' ),
        '2.0 2.2',
        'ReindexedText tag method translates range indices'
    );
    is_deeply (
        [ Tk86::splitList ( $text->tag ( 'ranges', 'via_tag' ) ) ],
        [ '1.0', '1.2' ],
        'ReindexedText tag query translates ranges back'
    );

    $text->tagAdd ( 'via_alias', '1.0', '1.2' );
    is (
        Tk86::invoke ( $text->PathName, 'tag', 'ranges', 'via_alias' ),
        '2.0 2.2',
        'ReindexedText tagAdd alias translates range indices'
    );
    is_deeply (
        [ Tk86::splitList ( $text->tagRanges ('via_alias') ) ],
        [ '1.0', '1.2' ],
        'ReindexedText tagRanges alias returns user indices'
    );

    is ( $text->tagNextrange ( 'via_tag', '1.0', 'end' ),
        '2.0', 'ReindexedText tagNextrange translates search start' );
    ok (
        !defined $text->tagNextrange ( 'via_tag', '1.2', 'end' ),
        'ReindexedText tagNextrange respects translated start boundary'
    );
    is ( $text->tagPrevrange ( 'via_tag', '1.2', '1.0' ),
        '2.0', 'ReindexedText tagPrevrange translates search index' );
    ok (
        !defined $text->tagPrevrange ( 'via_tag', '1.0', '1.0' ),
        'ReindexedText tagPrevrange respects translated start boundary'
    );

    my $geom = $mw->ReindexedText ( -linestart => 0 );
    $geom->pack;
    $geom->insert ( 'end', "alpha\nbeta\ngamma\n" );
    $mw->update;
    my @dump = $geom->dump ( '1.0', '1.2' );
    is_deeply ( \@dump, [ 'text', 'be', '2.0' ], 'ReindexedText dump translates index arguments' );
    is ( $geom->search ( '-forward', 'beta', '0.0' ),
        '2.0', 'ReindexedText search translates user search index' );

    my @dline = $geom->dlineinfo ('1.0');
    my @dLine = $geom->dLineInfo ('1.0');
    ok ( scalar(@dline) > 0, 'ReindexedText dlineinfo returns geometry' );
    is_deeply ( \@dLine, \@dline,
        'ReindexedText dLineInfo alias forwards through reindexed dlineinfo' );

    my $photo = $mw->Photo ( -width => 1, -height => 1 );
    $geom->imageCreate ( '1.0', -image => $photo );
    is ( $geom->imageCget ( '1.0', '-image' ),
        $photo->Name, 'ReindexedText imageCget alias translates embedded image index' );
    is ( Tk86::invoke ( $geom->PathName, 'image', 'cget', '2.0', '-image' ),
        $photo->Name, 'ReindexedText embedded image occupies native line 2' );

    $text->destroy;
    $geom->destroy;
    $photo->destroy;
}

# 2. ReindexedROText keeps the ReindexedText translation behavior when editable state is enabled.
{
    my $text = $mw->ReindexedROText ( -linestart => 0, -state => 'normal' );
    $text->insert ( 'end', "one\ntwo\n" );
    $text->mark   ( 'set', 'ro_mark', '1.0' );
    is ( raw_index ( $text, 'ro_mark' ),
        '2.0', 'ReindexedROText mark translates user index when state is normal' );
    is ( $text->index ('ro_mark'), '1.0', 'ReindexedROText mark returns translated user index' );
    $text->tagAdd ( 'ro_tag', '1.0', '1.2' );
    is (
        Tk86::invoke ( $text->PathName, 'tag', 'ranges', 'ro_tag' ),
        '2.0 2.2',
        'ReindexedROText tagAdd translates indices'
    );
    is_deeply (
        [ Tk86::splitList ( $text->tagRanges ('ro_tag') ) ],
        [ '1.0', '1.2' ],
        'ReindexedROText tagRanges returns user indices'
    );
    $text->destroy;
}

# 3. Generic alias forwarding continues to work on core widgets.
{
    my $entry = $mw->Entry;
    $entry->insert         ( 0, 'hello' );
    $entry->selectionRange ( 1, 4 );
    ok ( $entry->selectionPresent, 'Entry selectionRange alias selects text' );
    is ( $entry->getSelected, 'ell', 'Entry selectionRange forwards arguments' );

    my $canvas = $mw->Canvas              ( -width => 50, -height => 50 );
    my $item   = $canvas->createRectangle ( 1, 2, 10, 12, -fill => 'red' );
    ok ( defined $item, 'Canvas createRectangle alias returns an item id' );
    is ( $canvas->type ($item), 'rectangle', 'Canvas createRectangle creates rectangle item' );

    my $text = $mw->Text;
    $text->insert ( '1.0', 'abcdef' );
    $text->tagAdd ( 'mark', '1.0', '1.2' );
    is_deeply (
        [ Tk86::splitList ( $text->tagRanges ('mark') ) ],
        [ '1.0', '1.2' ],
        'Text tagAdd/tagRanges aliases preserve plain Text behavior'
    );

    $entry->destroy;
    $canvas->destroy;
    $text->destroy;
}

$mw->destroy;
done_testing ();
