#!/usr/bin/env perl
use v5.44;
use utf8;
use Tk86;

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 TixGrid drag and drop' );
$mw->geometry ('560x360');

my $status = $mw->Label ( -text => '셀을 누른 채 다른 셀로 끌어 보세요', -anchor => 'w' );
$status->pack ( -side => 'bottom', -fill => 'x' );

my $grid = $mw->TixGrid ( -selectunit => 'cell', -selectmode => 'single' );
$grid->pack ( -expand => 1, -fill => 'both' );

for my $y ( 0 .. 3 ) {
    for my $x ( 0 .. 4 ) {
        $grid->set ( $x, $y, -text => "($x,$y)" );
    }
}

$grid->configure (
    -browsecmd => sub {
        my ( $widget, $x, $y ) = @_;
        $status->configure ( -text => "선택: ($x,$y)" );
    },
    -dragcmd => sub {
        my ( $widget, $sx, $sy, $x, $y ) = @_;
        $status->configure ( -text => "드래그: ($sx,$sy) -> ($x,$y)" );
    },
    -dropcmd => sub {
        my ( $widget, $sx, $sy, $x, $y ) = @_;
        $status->configure ( -text => "드롭: ($sx,$sy) -> ($x,$y)" );
    },
);

$grid->Subwidget ('canvas')->bind (
    '<<TixGridDrop>>',
    sub {
        my @source = $grid->dragsite ('get');
        my @target = $grid->dropsite ('get');
        $status->configure ( -text => "가상 이벤트: @source -> @target" )
            if @source && @target;
    },
);

MainLoop;
