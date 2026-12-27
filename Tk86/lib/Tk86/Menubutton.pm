package Tk86::Menubutton;
use v5.44;
use utf8;
use parent 'Tk86::Widget';
use Tk86     ();
use Tk86::Ev ();

our $IN_MENUBUTTON;

my %META = (
    '-activebackground'    => [ 'activeBackground',    'Foreground',         '#ececec' ],
    '-activeforeground'    => [ 'activeForeground',    'Background',         'Black' ],
    '-anchor'              => [ 'anchor',              'Anchor',             'center' ],
    '-background'          => [ 'background',          'Background',         '#d9d9d9' ],
    '-bitmap'              => [ 'bitmap',              'Bitmap',             '' ],
    '-borderwidth'         => [ 'borderWidth',         'BorderWidth',        2 ],
    '-compound'            => [ 'compound',            'Compound',           'none' ],
    '-cursor'              => [ 'cursor',              'Cursor',             '' ],
    '-direction'           => [ 'direction',           'Direction',          'below' ],
    '-disabledforeground'  => [ 'disabledForeground',  'DisabledForeground', '#a3a3a3' ],
    '-font'                => [ 'font',                'Font',               'Helvetica -12 bold' ],
    '-foreground'          => [ 'foreground',          'Foreground',         'Black' ],
    '-height'              => [ 'height',              'Height',             0 ],
    '-highlightbackground' => [ 'highlightBackground', 'HighlightBackground', '#d9d9d9' ],
    '-highlightcolor'      => [ 'highlightColor',      'HighlightColor',      'Black' ],
    '-highlightthickness'  => [ 'highlightThickness',  'HighlightThickness',  0 ],
    '-image'               => [ 'image',               'Image',               undef ],
    '-indicatoron'         => [ 'indicatorOn',         'IndicatorOn',         0 ],
    '-justify'             => [ 'justify',             'Justify',             'center' ],
    '-menu'                => [ 'menu',                'Menu',                '' ],
    '-padx'                => [ 'padX',                'Pad',                 '4p' ],
    '-pady'                => [ 'padY',                'Pad',                 '3p' ],
    '-relief'              => [ 'relief',              'Relief',              'flat' ],
    '-state'               => [ 'state',               'State',               'normal' ],
    '-takefocus'           => [ 'takeFocus',           'TakeFocus',           0 ],
    '-text'                => [ 'text',                'Text',                '' ],
    '-textvariable'        => [ 'textVariable',        'Variable',            '' ],
    '-underline'           => [ 'underline',           'Underline',           -1 ],
    '-width'               => [ 'width',               'Width',                0 ],
    '-wraplength'          => [ 'wrapLength',          'WrapLength',           0 ],
);

sub _custom_option_meta ( $self, $option ) {
    if ( my $meta = $META{$option} ) {
        return @{$meta};
    }
    return $self->SUPER::_custom_option_meta ($option);
}

sub _custom_option_row ( $self, $option ) {
    return $self->_custom_option_row ('-borderwidth') if $option eq '-bd';
    return $self->_custom_option_row ('-background')  if $option eq '-bg';
    return $self->_custom_option_row ('-foreground')  if $option eq '-fg';
    return Tk86::Widget::_custom_option_row ( $self, $option )
        unless exists $META{$option};
    my $value = eval { $self->cget ($option) };
    $value = $self->{_exposed_options}{$option} if $@;
    my ( $db, $class, $default ) = @{ $META{$option} };
    return [ $option, $db, $class, $default, $value ];
}

sub _merge_custom_option_rows ( $self, @rows ) {
    my %meta = map { $_ => 1 } keys %META;
    my @out;
    my %placed;
    for my $row (@rows) {
        if ( ref($row) eq 'ARRAY' && defined( $row->[0] ) ) {
            my $option = $row->[0];
            if ( $option eq '-bd' ) {
                next if $placed{'-bd'}++;
                my $value = eval { $self->cget ('-borderwidth') };
                push @out, [ '-bd', 'borderWidth', 'BorderWidth', 2, $value ];
                next;
            }
            if ( $option eq '-bg' ) {
                next if $placed{'-bg'}++;
                my $value = eval { $self->cget ('-background') };
                push @out, [ '-bg', 'background', 'Background', '#d9d9d9', $value ];
                next;
            }
            if ( $option eq '-fg' ) {
                next if $placed{'-fg'}++;
                my $value = eval { $self->cget ('-foreground') };
                push @out, [ '-fg', 'foreground', 'Foreground', 'Black', $value ];
                next;
            }
            if ( $meta{$option} ) {
                next if $placed{$option}++;
                push @out, $self->_custom_option_row ($option);
                next;
            }
        }
        $placed{ $row->[0] }++ if ref($row) eq 'ARRAY' && defined( $row->[0] );
        push @out, $row;
    }
    return @out;
}

sub configure ( $self, @args ) {
    if ( @args > 1 && @args % 2 == 0 ) {
        $self->SUPER::configure (@args);
        return wantarray ? () : '';
    }
    return $self->SUPER::configure (@args);
}

sub cget ( $self, $option ) {
    $option = '-borderwidth' if $option eq '-bd';
    $option = '-background'  if $option eq '-bg';
    $option = '-foreground'  if $option eq '-fg';
    my $value = $self->SUPER::cget ($option);
    return undef
        if defined($value)
        && !ref($value)
        && $value eq ''
        && $option =~ /\A-(?:bitmap|cursor|image|menu|textvariable)\z/;
    return $value;
}

sub ClassInit ( $class, $mw = undef ) {
    return $class unless defined($mw);
    $mw->bindClass ( $class, '<Return>', 'tk::MbPost %W; tk::MenuFirstEntry [%W cget -menu]' );
    return $class;
}

sub new ( $class, $parent, %args ) {
    if ( exists $args{-bd} && !exists $args{-borderwidth} ) {
        $args{-borderwidth} = delete $args{-bd};
    }
    else {
        delete $args{-bd};
    }
    if ( exists $args{-bg} && !exists $args{-background} ) {
        $args{-background} = delete $args{-bg};
    }
    else {
        delete $args{-bg};
    }
    if ( exists $args{-fg} && !exists $args{-foreground} ) {
        $args{-foreground} = delete $args{-fg};
    }
    else {
        delete $args{-fg};
    }
    $args{-borderwidth}      = 2                    unless exists $args{-borderwidth};
    $args{-activeforeground} = 'Black'              unless exists $args{-activeforeground};
    $args{-foreground}       = 'Black'              unless exists $args{-foreground};
    $args{-highlightcolor}   = 'Black'              unless exists $args{-highlightcolor};
    $args{-font}             = 'Helvetica -12 bold' unless exists $args{-font};
    my $items   = delete $args{-menuitems};
    my $tearoff = delete $args{-tearoff};
    my $menu    = $args{-menu};
    delete $args{-menu}
        if defined($menu) && blessed ($menu) && $menu->isa ('Tk86::Menu');
    my $self = $class->_create ( $parent, 'menubutton', 'menubutton', %args );
    $class->ClassInit ( $self->MainWindow );
    $self->{_menu} = $menu
        if defined($menu) && blessed ($menu) && $menu->isa ('Tk86::Menu');
    $self->configure ( -menu => $menu )
        if defined($menu) && blessed ($menu) && $menu->isa ('Tk86::Menu');

    if ( defined($tearoff) ) {
        $self->menu ( -tearoff => $tearoff );
    }
    elsif ( defined($items) ) {
        $self->menu;
    }
    $self->AddItems ( @{$items} ) if defined($items);
    $self->bind     ( '<Enter>', sub { return $self->Enter } );
    $self->bind     ( '<Leave>', sub { return $self->Leave } );
    $self->bind (
        '<ButtonPress-1>',
        [
            sub {
                my ( $widget, $x, $y ) = @_;
                return $self->ButtonDown ( $x, $y );
            },
            Tk86::Ev->new ('X'),
            Tk86::Ev->new ('Y')
        ]
    );
    $self->bind ( '<ButtonRelease-1>', sub { return $self->ButtonUp } );
    $self->bind (
        '<Motion>',
        [
            sub {
                my ( $widget, $x, $y ) = @_;
                return $self->Motion ( 'up', $x, $y );
            },
            Tk86::Ev->new ('X'),
            Tk86::Ev->new ('Y')
        ]
    );
    $self->bind (
        '<B1-Motion>',
        [
            sub {
                my ( $widget, $x, $y ) = @_;
                return $self->Motion ( 'down', $x, $y );
            },
            Tk86::Ev->new ('X'),
            Tk86::Ev->new ('Y')
        ]
    );
    return $self;
}

sub menu ( $self, %args ) {
    $self->_require_alive;
    my $menu = $self->{_menu};
    if ( !$menu ) {
        $menu = $self->Menu (%args);
        $self->{_menu} = $menu;
        $self->configure ( -menu => $menu );
    }
    elsif (%args) {
        $menu->configure (%args);
    }
    return $menu;
}

sub AddItems ( $self, @items ) {
    my $menu = $self->menu;
    for my $item (@items) {
        if ( !ref($item) ) {
            $menu->separator;
            next;
        }
        my ( $type, $label, %args ) = @{$item};
        $args{-label} = $label if defined($label) && !exists $args{-label};
        $menu->$type (%args);
    }
    return 0;
}

sub Post ( $self, $x = undef, $y = undef ) {
    $self->_require_alive;
    return if ( $self->cget ('-state') // 'normal' ) eq 'disabled';
    my $menu = $self->menu;
    my $last = $menu->index ('last');
    return if defined($last) && $last eq 'none';
    $x //= $self->rootx;
    $y //= $self->rooty + $self->Height;
    $menu->post     ( $x, $y );
    $menu->activate ('none');
    return $self;
}

sub Unpost ($self) {
    $self->_require_alive;
    $self->menu->unpost;
    return $self;
}

sub PostFirst ($self) {
    $self->_require_alive;
    $self->Post;
    my $menu = $self->menu;
    $menu->FirstEntry if $menu;
    return $self;
}

sub Enter ($self) {
    $self->_require_alive;
    $self->configure ( -state => 'active' )
        unless ( $self->cget ('-state') // 'normal' ) eq 'disabled';
    return '';
}

sub Leave ($self) {
    $self->_require_alive;
    $self->configure ( -state => 'normal' )
        if ( $self->cget ('-state') // 'normal' ) eq 'active';
    return '';
}

sub ButtonDown ( $self, @args ) {
    $self->Post (@args);
    return $self;
}

sub ButtonUp ($self) {
    $self->Unpost;
    return $self;
}

sub Motion ( $self, $updown = 'up', $x = undef, $y = undef ) {
    return $self unless defined($x) && defined($y);
    my $path = eval { Tk86::invoke ( 'winfo', 'containing', $x, $y ) };
    return $self unless defined($path) && length($path);
    my $new = $self->MainWindow->_find_widget ($path);
    return $self unless $new && $new->isa ('Tk86::Menubutton');
    if ( $IN_MENUBUTTON && $IN_MENUBUTTON != $new ) {
        $IN_MENUBUTTON->Leave if $IN_MENUBUTTON->Exists;
    }
    $IN_MENUBUTTON = $new;
    if ( ( $updown // 'up' ) eq 'down' ) {
        $new->Post ( $x, $y ) unless $new->cget ('-indicatoron');
    }
    else {
        $new->Enter;
    }
    return $self;
}

sub FindMenu ( $self, $char = undef ) {
    $self->_require_alive;
    my $underline = $self->cget ('-underline');
    return unless defined($underline) && $underline >= 0;
    return if ( $self->cget ('-state') // 'normal' ) eq 'disabled';
    my $text = $self->cget ('-text');
    my $key  = defined($text) ? substr( lc($text), $underline, 1 ) : '';
    return unless !defined($char) || $char eq '' || lc($char) eq $key;
    return $self;
}

sub _release_global ($self) {
    undef $IN_MENUBUTTON if $IN_MENUBUTTON && $IN_MENUBUTTON == $self;
    return;
}

sub destroy ($self) {
    $self->_release_global;
    return $self->SUPER::destroy;
}

sub DESTROY ($self) {
    $self->_release_global;
    return;
}

sub separator   ( $self, @args ) { return $self->menu->separator (@args) }
sub command     ( $self, %args ) { return $self->menu->command (%args) }
sub cascade     ( $self, %args ) { return $self->menu->cascade (%args) }
sub checkbutton ( $self, %args ) { return $self->menu->checkbutton (%args) }
sub radiobutton ( $self, %args ) { return $self->menu->radiobutton (%args) }

sub entryconfigure ( $self, @args ) {
    return $self->menu->entryconfigure (@args);
}
sub entrycget ( $self, @args ) { return $self->menu->entrycget (@args) }

1;
