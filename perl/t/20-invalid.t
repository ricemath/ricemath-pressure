use strict;
use warnings;
use Test2::V0;
use lib 't/lib';
use PressureTest qw(require_repo reference_rows enum_option header_functions);
use Math::RiceMath::Pressure;

require_repo();

my $E = 'Math::RiceMath::Pressure::Error';
my %first;    # function => arguments of its first reference row
for my $row ( reference_rows() ) {
    next if $first{ $row->{function} };
    my $spec = $Math::RiceMath::Pressure::Functions::FUNCTIONS{ $row->{function} };
    my @word = $row->{option} eq '-' ? () : split /:/, $row->{option};
    my @in   = @{ $row->{inputs} };
    $first{ $row->{function} } = [ map { $_->[1] eq 'd' ? shift(@in) + 0 : enum_option( $_->[2], shift @word ) } @{ $spec->{args} } ];
}

sub failure {
    my ($code) = @_;
    return eval { $code->(); 1 } ? undef : $@;
}

for my $name ( sort keys %{ header_functions() } ) {
    my $f = Math::RiceMath::Pressure->can($name);

    # A function without a reference row gets 1 for each number and the member 0 for each enum.
    my $good  = $first{$name} // [ map { $_->[1] eq 'd' ? 1 : 0 } @{ $Math::RiceMath::Pressure::Functions::FUNCTIONS{$name}{args} } ];
    my ($pos) = grep { $Math::RiceMath::Pressure::Functions::FUNCTIONS{$name}{args}[$_][1] eq 'd' } 0 .. $#{$good};
    my @bad   = @{$good};
    $bad[$pos] = 'nan';
    my $err = failure( sub { $f->(@bad) } );
    isa_ok( $err, [$E], "$name: a NaN is an error object" ) or next;
    like( $err->kind, qr/\A(?:NotFinite|OutOfRange)\z/, "$name: kind" );
    is( $err->argument, $Math::RiceMath::Pressure::Functions::FUNCTIONS{$name}{args}[$pos][0], "$name: the argument name" )
        if $err->kind eq 'NotFinite' || $err->argument;
    ok( length $err->reason, "$name: the reason is not empty" );
    my $few = failure( sub { $f->( @{$good}[ 1 .. $#{$good} ] ) } );
    is( $few && $few->kind, 'BadArgument', "$name: too few arguments" );
}

my $err = failure( sub { Math::RiceMath::Pressure::lame_radial_stress( 'x', 0, 0.05, 0.1, 0.05 ) } );
is( $err->kind, 'NotFinite', 'text is not a number' );
$err = failure( sub { Math::RiceMath::Pressure::lame_radial_stress( 1, 0, 0.05, 0.1, 0.05, { std_dev => [ -1, 0, 0, 0, 0 ] } ) } );
is( $err->kind, 'BadStdDev', 'a negative std_dev' );
$err = failure( sub { Math::RiceMath::Pressure::lame_radial_stress( 1, 0, 0.05, 0.1, 0.05, { std_dev => [1] } ) } );
is( $err->kind, 'BadStdDev', 'std_dev of wrong length' );
$err = failure( sub { Math::RiceMath::Pressure::lame_radial_stress( 1, 0, 0.05, 0.1, 0.05, { correlation => [ [1] ] } ) } );
is( $err->kind, 'BadCorrelation', 'correlation without std_dev' );
$err = failure( sub { Math::RiceMath::Pressure::lame_radial_stress( 1, 0, 0.05, 0.1, 0.05, { nope => 1 } ) } );
is( $err->kind, 'BadArgument', 'unknown option' );
$err = failure( sub { Math::RiceMath::Pressure::lame_radial_stress( 1, 0, 0.05, 0.1, 0.05, { settings => 5 } ) } );
is( $err->kind, 'BadSetting', 'settings must be a Settings object' );
like( "$err", qr/BadSetting \(settings\)/, 'the error text names kind and argument' );
done_testing;
