package Tk86::CoreWidget;
use v5.44;
use parent 'Tk86::Widget';

sub _option_meta   { return {} }
sub _empty_options { return {} }
sub _core_defaults { return () }

sub _custom_option_meta ( $self, $option ) {
    my $meta = $self->_option_meta;
    if ( my $entry = $meta->{$option} ) {
        return @{$entry};
    }
    return $self->SUPER::_custom_option_meta ($option);
}

sub _custom_option_row ( $self, $option ) {
    return $self->_custom_option_row ('-borderwidth') if $option eq '-bd';
    return $self->_custom_option_row ('-background')  if $option eq '-bg';
    return $self->_custom_option_row ('-foreground')  if $option eq '-fg';
    my $meta = $self->_option_meta;
    return Tk86::Widget::_custom_option_row ( $self, $option )
        unless exists $meta->{$option};
    my $value = eval { $self->cget ($option) };
    $value = $self->{_exposed_options}{$option} if $@;
    my ( $db, $class, $default ) = @{ $meta->{$option} };
    return [ $option, $db, $class, $default, $value ];
}

sub _merge_custom_option_rows ( $self, @rows ) {
    my $meta_map = $self->_option_meta;
    my %meta     = map { $_ => 1 } keys %{$meta_map};
    my @out;
    my %placed;
    for my $row (@rows) {
        if ( ref($row) eq 'ARRAY' && defined( $row->[0] ) ) {
            my $option = $row->[0];
            if ( $option eq '-bd' ) {
                next if $placed{'-bd'}++;
                my $value = eval { $self->cget ('-borderwidth') };
                push @out,
                    [ '-bd', 'borderWidth', 'BorderWidth', $meta_map->{'-borderwidth'}[2], $value ];
                next;
            }
            if ( $option eq '-bg' ) {
                next if $placed{'-bg'}++;
                my $value = eval { $self->cget ('-background') };
                push @out,
                    [ '-bg', 'background', 'Background', $meta_map->{'-background'}[2], $value ];
                next;
            }
            if ( $option eq '-fg' ) {
                next if $placed{'-fg'}++;
                my $value = eval { $self->cget ('-foreground') };
                push @out,
                    [ '-fg', 'foreground', 'Foreground', $meta_map->{'-foreground'}[2], $value ];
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

sub cget ( $self, $option ) {
    $option = '-borderwidth' if $option eq '-bd';
    $option = '-background'  if $option eq '-bg';
    $option = '-foreground'  if $option eq '-fg';
    my $value = $self->SUPER::cget ($option);
    if ( defined($value) && !ref($value) && $value eq '' ) {
        my $empty = $self->_empty_options;
        return undef if $empty->{$option};
    }
    return $value;
}

sub new ( $class, $parent, %args ) {
    my %aliases = (
        '-bd' => '-borderwidth',
        '-bg' => '-background',
        '-fg' => '-foreground',
    );
    for my $alias ( keys %aliases ) {
        my $canonical = $aliases{$alias};
        if ( exists $args{$alias} && !exists $args{$canonical} ) {
            $args{$canonical} = delete $args{$alias};
        }
        else {
            delete $args{$alias};
        }
    }
    my %defaults = $class->_core_defaults;
    for my $option ( keys %defaults ) {
        $args{$option} = $defaults{$option} unless exists $args{$option};
    }
    return $class->SUPER::new ( $parent, %args );
}

1;
