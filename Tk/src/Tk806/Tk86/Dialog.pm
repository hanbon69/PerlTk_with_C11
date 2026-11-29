package Tk::Tk86::Dialog;
use v5.44;
use utf8;
use parent 'Tk::Tk86::DialogBox';
use Tk::Tk86 ();

sub new ( $class, $parent, %args ) {
    my $text   = delete $args{-text} // '';
    my $bitmap = delete $args{-bitmap};
    my $image  = delete $args{-image};
    my $font   = delete $args{-font};
    my $self   = $class->SUPER::new ( $parent, %args );
    my $top    = $self->Subwidget ('top');
    my $icon   = $top->Label;
    $icon->configure ( -bitmap => $bitmap ) if defined($bitmap);
    $icon->configure ( -image  => $image )  if defined($image);
    $icon->pack      ( -side => 'left', -padx => '3m', -pady => '3m' );
    my $message = $top->Label ( -wraplength => '3i', -justify => 'left', -text => $text );
    $message->configure ( -font => $font ) if defined($font);
    $message->pack (
        -side   => 'right',
        -expand => 1,
        -fill   => 'both',
        -padx   => '3m',
        -pady   => '3m'
    );
    $self->Advertise ( 'message' => $message );
    $self->Advertise ( 'bitmap'  => $icon );
    return $self;
}

sub configure ( $self, %args ) {
    my $message = $self->Subwidget ('message');
    my $icon    = $self->Subwidget ('bitmap');
    $message->configure ( -text   => $args{-text} )   if exists $args{-text};
    $message->configure ( -font   => $args{-font} )   if exists $args{-font};
    $icon->configure    ( -bitmap => $args{-bitmap} ) if exists $args{-bitmap};
    $icon->configure    ( -image  => $args{-image} )  if exists $args{-image};
    delete @args{qw(-text -font -bitmap -image)};
    return $self->SUPER::configure (%args);
}

sub cget ( $self, $option ) {
    return $self->Subwidget   ('message')->cget ('-text')  if $option eq '-text';
    return $self->Subwidget   ('message')->cget ('-font')  if $option eq '-font';
    return $self->Subwidget   ('bitmap')->cget ('-bitmap') if $option eq '-bitmap';
    return $self->Subwidget   ('bitmap')->cget ('-image')  if $option eq '-image';
    return $self->SUPER::cget ($option);
}

1;
