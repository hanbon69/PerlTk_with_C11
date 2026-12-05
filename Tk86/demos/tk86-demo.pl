#!/usr/bin/env perl
use v5.44;
use utf8;
use Tk86;
use Tk86::Resources ();

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 demo' );
$mw->geometry ('520x320');

my $icon = Tk86::Resources::image_path ('tk86-icon.gif');
my $photo = $mw->Photo ( -file => $icon ) if -f $icon;

my $header = $mw->Label (
    -text  => 'Tk86 - Tcl/Tk 8.6 기반 독립 Perl GUI',
    -font  => 'TkHeadingFont',
)->pack ( -side => 'top', -fill => 'x', -pady => 8 );

my $status = $mw->Label ( -text => '준비됨', -anchor => 'w' );
$status->pack ( -side => 'bottom', -fill => 'x' );

my $frame = $mw->Frame;
$frame->pack ( -expand => 1, -fill => 'both', -padx => 12, -pady => 8 );

my $count = 0;
my $button = $frame->Button (
    -text    => '버튼 누르기',
    -command => sub {
        $status->configure ( -text => '버튼을 ' . ++$count . '번 눌렀습니다' );
    },
);
$button->pack ( -side => 'left', -padx => 4 );

my $entry = $frame->Entry ( -width => 24 );
$entry->pack ( -side => 'left', -fill => 'x', -expand => 1, -padx => 4 );
$entry->insert ( 'end', '여기에 입력하세요' );

if ($photo) {
    my $image_label = $frame->Label ( -image => $photo );
    $image_label->pack ( -side => 'right', -padx => 4 );
}

MainLoop;
