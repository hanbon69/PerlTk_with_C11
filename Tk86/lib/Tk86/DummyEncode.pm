package Tk86::DummyEncode;
use v5.44;

sub getEncoding ( $class, $name ) {
    return undef unless defined($name) && $name =~ /(iso8859-1|X11ControlChars)/;
    my $package = $name;
    $package =~ s/\W+/_/g;
    return bless { Name => $name }, $class . '::' . $package;
}

sub encode {
    my ( $self, $text, $check ) = @_;
    $_[1] = '' if $check;
    return $text;
}

sub decode {
    my ( $self, $bytes, $check ) = @_;
    $_[1] = '' if $check;
    return $bytes;
}

package Tk86::DummyEncode::iso8859_1;

sub encode {
    my ( $self, $text, $check ) = @_;
    $_[1] = '' if $check;
    return $text;
}

sub decode {
    my ( $self, $bytes, $check ) = @_;
    $_[1] = '' if $check;
    return $bytes;
}

package Tk86::DummyEncode::X11ControlChars;

sub encode {
    my ( $self, $text, $check ) = @_;
    my $result = join '', map { sprintf "\\x{%x}", ord($_) } split //, $text;
    $_[1] = '' if $check;
    return $result;
}

1;
