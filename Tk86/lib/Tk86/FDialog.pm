package Tk86::FDialog;
use v5.44;
use parent 'Tk86::FBox';

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -title -initialdir -initialfile -filetypes -multiple -defaultextension -confirmoverwrite -typevariable -create -filter -directory -directoryonly -type -force -sortcmd )
);

1;
