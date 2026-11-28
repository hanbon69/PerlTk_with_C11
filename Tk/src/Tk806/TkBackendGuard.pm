package TkBackendGuard;
use v5.44;

our $OWNER;

sub claim ($backend) {
    die "Tk backends are mutually exclusive: " . "$OWNER is already loaded; cannot load $backend\n"
        if defined($OWNER) && $OWNER ne $backend;

    $OWNER = $backend;
    return builtin::true;
}

sub owner () { $OWNER }

1;
