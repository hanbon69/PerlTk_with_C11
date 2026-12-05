package Tk::AddScrollbars;

use strict;
require Tk::Frame;

# Tk::Frame has provided AddScrollbars since the 8.4 series.  Some widget
# classes reach Tk::Widget::AUTOLOAD before Perl's method cache sees the
# inherited method, which makes AUTOLOAD try to require Tk/AddScrollbars.pm.
# Keep that historical module name as a compatibility alias.
*Tk::Widget::AddScrollbars = \&Tk::Frame::AddScrollbars;

1;
