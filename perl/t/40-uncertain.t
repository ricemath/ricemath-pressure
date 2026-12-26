use strict;
use warnings;
use Test2::V0;
use Math::RiceMath::Pressure qw(:all);

my @in    = ( 50e6, 0, 0.05, 0.1,  0.05 );
my @sd    = ( 1e5,  0, 1e-4, 1e-4, 1e-4 );
my $plain = lame_radial_stress(@in);
my $u     = lame_radial_stress( @in, { std_dev => \@sd } );
is( $u->{value}, $plain, 'the uncertain value is the plain value' );
ok( $u->{std_dev} > 0, 'a positive standard deviation' );
is( $u->{warning}, undef, 'no warning' );

my @identity = map {
    my $i = $_;
    [ map { $_ == $i ? 1 : 0 } 0 .. 4 ]
} 0 .. 4;
my $c = lame_radial_stress( @in, { std_dev => \@sd, correlation => \@identity } );
is( $c->{std_dev}, $u->{std_dev}, 'an identity correlation changes nothing' );
my @full = map { [ (1) x 5 ] } 0 .. 4;
my $f    = eval { lame_radial_stress( @in, { std_dev => \@sd, correlation => \@full } ) };
ok( defined $f || $@->kind eq 'BadCorrelation', 'a full correlation is used or refused with BadCorrelation' );
my $e = eval { lame_radial_stress( @in, { std_dev => \@sd, correlation => [ [1] ] } ); 1 } ? undef : $@;
is( $e->kind, 'BadCorrelation', 'a correlation of the wrong size' );

my $zero = lame_radial_stress( @in, { std_dev => [ (0) x 5 ] } );
is( $zero->{std_dev}, 0, 'a zero standard deviation gives zero' );

# A result with several outputs: each one is an uncertain number; enum names are accepted.
my $m = thin_wall_membrane_stresses( 1e6, 0.5, 0.01, 'cylinder', 'closed', { std_dev => [ 1e4, 0, 0 ] } );
is( [ sort keys %{$m} ], [qw(axial hoop radial)], 'outputs of a record' );
is( $m->{hoop}{value},   25e6 * 2,                'hoop value' );
is( $m->{hoop}{std_dev}, 500000,                  'hoop standard deviation' );
my $plain_m = thin_wall_membrane_stresses( 1e6, 0.5, 0.01, 0, 1 );
is( $plain_m->{hoop}, 50e6, 'numbers for enums' );

done_testing;
