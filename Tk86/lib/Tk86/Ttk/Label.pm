package Tk86::Ttk::Label;
use v5.44;
use parent 'Tk86::Ttk::Widget';

my %DEFAULT_OPTION = (
    '-anchor'  => 'w',
    '-justify' => 'left',
);

sub _normalize_option ( $option, $value ) {
    return $value unless defined($option) && defined($value);
    my $name = lc($option);
    return $DEFAULT_OPTION{$name}
        if exists $DEFAULT_OPTION{$name} && $value eq '';
    return $value;
}

sub _normalize_row ($row) {
    if ( ref($row) eq 'ARRAY' && @{$row} >= 5 ) {
        $row->[4] = _normalize_option ( $row->[0], $row->[4] );
    }
    return $row;
}

sub cget ( $self, $option ) {
    return _normalize_option ( $option, $self->SUPER::cget ($option) );
}

sub configure ( $self, @args ) {
    if ( !@args ) {
        if (wantarray) {
            my @rows = $self->SUPER::configure (@args);
            _normalize_row ($_) for @rows;
            return @rows;
        }
        my $rows = $self->SUPER::configure (@args);
        _normalize_row ($_) for @{$rows};
        return $rows;
    }
    if ( @args == 1 ) {
        my $row = _normalize_row ( scalar $self->SUPER::configure (@args) );
        return Tk86::list_result ($row);
    }
    return $self->SUPER::configure (@args);
}

1;
