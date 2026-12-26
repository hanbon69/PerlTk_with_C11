package Tk86::Menu::Item;
use v5.44;
use utf8;
use Carp;

sub new ( $class, $menu, %minfo ) {
    my $kind   = $class->kind;
    my $invoke = delete $minfo{-invoke};
    my $name   = $minfo{-label};
    if ( defined($kind) ) {
        if ( defined($name) && !defined( $minfo{-underline} ) ) {
            my $clean = $name;
            if ( $clean =~ s/^(.*)~/$1/ ) {
                $minfo{-underline} = length($1);
                $name              = $clean;
                $minfo{-label}     = $clean;
            }
        }
        if ( !defined($name) ) {
            $name = $minfo{-bitmap} // $minfo{-image};
            croak ('No -label') unless defined($name);
            $minfo{-label} = $name;
        }
        $class->PreInit ( $menu, \%minfo );
        $menu->add      ( $kind, %minfo );
        my $index = $menu->index ('end');
        $menu->invoke ($index) if $invoke;
        return bless [ $menu, $index, $name ], $class;
    }
    $menu->add ('separator');
    return bless [ $menu, $menu->index ('end'), undef ], $class;
}

sub PreInit ( $class, $menu, $minfo ) { return }

sub _current_index ($self) {
    my ( $menu, $stored, $name ) = @{$self};
    return $menu->index ($name) if defined($name) && $name ne '';
    return $stored;
}

sub configure ( $self, @args ) {
    my $menu  = $self->parentMenu;
    my $index = $self->_current_index;
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args = @args;
    $self->[2] = $args{-label} if exists $args{-label};
    $menu->entryconfigure ( $index, %args );
    return;
}

sub cget ( $self, $option ) {
    return $self->parentMenu->entrycget ( $self->_current_index, $option );
}

sub entrycget ( $self, $option ) {
    return $self->cget ($option);
}

sub invoke ($self) {
    my $menu = $self->parentMenu;
    return $menu->invoke ( $self->_current_index );
}

sub delete ($self) {
    my $menu = $self->parentMenu;
    $menu->delete ( $self->_current_index );
    return;
}

sub type ($self) {
    return $self->kind // 'separator';
}

sub parentMenu ($self)  { return $self->[0] }
sub index      ($self)  { return $self->_current_index }
sub kind       ($class) { return 'command' }

1;

package Tk86::Menu::Separator;
use v5.44;
use parent -norequire, 'Tk86::Menu::Item';
sub kind ($self) { return undef }

package Tk86::Menu::Button;
use v5.44;
use parent -norequire, 'Tk86::Menu::Item';
sub kind ($self) { return 'command' }

package Tk86::Menu::Cascade;
use v5.44;
use parent -norequire, 'Tk86::Menu::Item';

sub kind ($self) { return 'cascade' }

sub PreInit ( $class, $menu, $minfo ) {
    my $tearoff     = delete $minfo->{-tearoff};
    my $items       = delete $minfo->{-menuitems};
    my $widgetvar   = delete $minfo->{-menuvar};
    my $postcommand = delete $minfo->{-postcommand};
    my $name        = delete $minfo->{Name};
    $name = $minfo->{-label} unless defined $name;
    if ( !defined $minfo->{-menu} ) {
        my %args;
        $args{Name}         = $name        if defined $name;
        $args{-tearoff}     = $tearoff     if defined($tearoff);
        $args{-menuitems}   = $items       if defined($items);
        $args{-postcommand} = $postcommand if defined($postcommand);
        $minfo->{-menu}     = $menu->Menu (%args);
    }
    $$widgetvar = $minfo->{-menu} if defined($widgetvar) && ref($widgetvar);
    return;
}

sub menu ( $self, %args ) {
    my $parent = $self->parentMenu;
    my $menu   = eval { $self->cget ('-menu') };
    if ( !defined($menu) || !ref($menu) ) {
        my $label = eval { $self->cget ('-label') };
        warn "Had to (re-)create menu for $label\n" if defined $label;
        my %options = %args;
        $options{Name} = $label
            if defined($label) && length($label) && !exists $options{Name};
        $menu = $parent->Menu (%options);
        $self->configure ( -menu => $menu );
    }
    elsif (%args) {
        $menu->configure (%args);
    }
    return $menu;
}

sub separator   ( $self, @args ) { return $self->menu->Separator (@args) }
sub command     ( $self, @args ) { return $self->menu->Command (@args) }
sub cascade     ( $self, @args ) { return $self->menu->Cascade (@args) }
sub checkbutton ( $self, @args ) { return $self->menu->Checkbutton (@args) }
sub radiobutton ( $self, @args ) { return $self->menu->Radiobutton (@args) }

sub pack ( $self, @args ) {
    warn "Cannot 'pack' $self - done automatically" if $^W;
    return;
}

package Tk86::Menu::Checkbutton;
use v5.44;
use parent -norequire, 'Tk86::Menu::Item';
sub kind ($self) { return 'checkbutton' }

package Tk86::Menu::Radiobutton;
use v5.44;
use parent -norequire, 'Tk86::Menu::Item';
sub kind ($self) { return 'radiobutton' }

1;
