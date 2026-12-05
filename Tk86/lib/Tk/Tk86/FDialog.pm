package Tk::Tk86::FDialog;
use v5.44;
use parent 'Tk::Tk86::FBox';

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -title -initialdir -initialfile -filetypes -multiple -defaultextension -confirmoverwrite -typevariable -create -filter -directory )
);

1;
