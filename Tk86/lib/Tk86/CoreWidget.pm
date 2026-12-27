package Tk86::CoreWidget;
use v5.44;
use parent 'Tk86::Widget';

sub _option_meta   { return {} }
sub _empty_options { return {} }
sub _core_defaults { return () }

sub _option_aliases {
    return {
        '-bd' => '-borderwidth',
        '-bg' => '-background',
        '-fg' => '-foreground',
    };
}

sub _normalize_option_value ( $self, $option, $value ) {
    return $value;
}

sub _custom_option_meta ( $self, $option ) {
    my $meta = $self->_option_meta;
    if ( my $entry = $meta->{$option} ) {
        return @{$entry};
    }
    return $self->SUPER::_custom_option_meta ($option);
}

sub _custom_option_row ( $self, $option ) {
    my $aliases = $self->_option_aliases;
    if ( my $canonical = $aliases->{$option} ) {
        return $self->_custom_option_row ($canonical);
    }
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
    my $aliases  = $self->_option_aliases;
    my @out;
    my %placed;
    for my $row (@rows) {
        if ( ref($row) eq 'ARRAY' && defined( $row->[0] ) ) {
            my $option = $row->[0];
            if ( my $canonical = $aliases->{$option} ) {
                next if $placed{$option}++;
                my $value = eval { $self->cget ($canonical) };
                my ( $db, $class, $default ) =
                    exists $meta_map->{$canonical}
                    ? @{ $meta_map->{$canonical} }
                    : ( undef, undef, undef );
                push @out, [ $option, $db, $class, $default, $value ];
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
    for my $option ( sort keys %{$meta_map} ) {
        next if $placed{$option}++;
        push @out, $self->_custom_option_row ($option);
    }
    for my $alias ( sort keys %{$aliases} ) {
        next if $placed{$alias}++;
        my $canonical = $aliases->{$alias};
        my $value     = eval { $self->cget ($canonical) };
        my ( $db, $class, $default ) =
            exists $meta_map->{$canonical}
            ? @{ $meta_map->{$canonical} }
            : ( undef, undef, undef );
        push @out, [ $alias, $db, $class, $default, $value ];
    }
    return @out;
}

sub configure {
    my ( $self, @args ) = @_;
    if ( @args > 1 && @args % 2 == 0 ) {
        $self->SUPER::configure (@args);
        return wantarray ? () : '';
    }
    return $self->SUPER::configure (@args);
}

sub cget ( $self, $option ) {
    my $aliases = $self->_option_aliases;
    $option = $aliases->{$option} if exists $aliases->{$option};
    my $value = $self->SUPER::cget ($option);
    if ( defined($value) && !ref($value) && $value eq '' ) {
        my $empty = $self->_empty_options;
        return undef if $empty->{$option};
    }
    return $self->_normalize_option_value ( $option, $value );
}

sub new ( $class, $parent, %args ) {
    my $aliases = $class->_option_aliases;
    for my $alias ( keys %{$aliases} ) {
        my $canonical = $aliases->{$alias};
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
