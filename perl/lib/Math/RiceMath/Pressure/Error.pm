package Math::RiceMath::Pressure::Error;
use strict;
use warnings;
use overload '""' => \&message, 'bool' => sub { 1 }, fallback => 1;

our $VERSION = '0.1.0';

# Status codes of the C library (capi/include/ricemath_pressure.h).
my %KIND_BY_CODE = (
    1   => 'OutOfRange',
    2   => 'NotFinite',
    3   => 'BadSetting',
    10  => 'BadStdDev',
    11  => 'BadCorrelation',
    12  => 'Unavailable',
    13  => 'LengthMismatch',
    20  => 'UnknownKey',
    21  => 'UnknownSet',
    22  => 'BadNumber',
    23  => 'OutOfRange',
    24  => 'NegativeStdDev',
    25  => 'BadSyntax',
    26  => 'TooDeep',
    27  => 'DuplicateKey',
    28  => 'DuplicateSection',
    29  => 'NotSupported',
    100 => 'NullPointer',
    101 => 'Internal',
    102 => 'BufferTooSmall',
);

sub new {
    my ( $class, %arg ) = @_;
    my $self = {
        kind      => $arg{kind}     // 'Internal',
        argument  => $arg{argument} // q{},
        reason    => $arg{reason}   // q{},
        line      => $arg{line}     // 0,
        path      => $arg{path},
        bad_index => $arg{bad_index},
    };
    return bless $self, $class;
}

sub from_status {
    my ( $class, $code, %arg ) = @_;
    my $kind = $KIND_BY_CODE{$code} // "Status$code";
    return $class->new( %arg, kind => $kind );
}

sub throw {
    my ( $class, @arg ) = @_;
    die $class->new(@arg);
}

sub kind      { return $_[0]{kind} }
sub argument  { return $_[0]{argument} }
sub reason    { return $_[0]{reason} }
sub line      { return $_[0]{line} }
sub path      { return $_[0]{path} }
sub bad_index { return $_[0]{bad_index} }

sub message {
    my ($self) = @_;
    my $text = q{};
    $text .= "$self->{path}: "      if defined $self->{path};
    $text .= "line $self->{line}: " if $self->{line};
    $text .= $self->{kind};
    $text .= " ($self->{argument})" if length $self->{argument};
    $text .= ": $self->{reason}"    if length $self->{reason};
    return $text;
}

1;
