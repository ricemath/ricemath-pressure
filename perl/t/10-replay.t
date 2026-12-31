use strict;
use warnings;
use Test2::V0;
use lib 't/lib';
use PressureTest qw(require_repo reference_rows enum_option);
use Math::RiceMath::Pressure;

require_repo();

my @rows = reference_rows();
ok( scalar @rows, 'reference rows found' ) or bail_out('no reference row');

sub close_to {
    my ( $got, $want, $rel, $scale ) = @_;
    return abs( $got - $want ) <= $rel * abs($want) + 1e-12 * $scale;
}

for my $row (@rows) {
    my $name = $row->{function};
    my $spec = $Math::RiceMath::Pressure::Functions::FUNCTIONS{$name};
    my @word = $row->{option} eq '-' ? () : split /:/, $row->{option};
    my ( @args, @numbers );
    for my $def ( @{ $spec->{args} } ) {
        if ( $def->[1] eq 'd' ) { my $v = shift @{ $row->{inputs} }; push @args, $v + 0; push @numbers, $v + 0 }
        else                    { push @args, enum_option( $def->[2], shift @word ) }
    }
    my ($scale) = sort { $b <=> $a } map { abs } @numbers;
    my $label   = "$name $row->{case} $row->{output}";
    my $got     = Math::RiceMath::Pressure->can($name)->(@args);
    my $value   = ref $got ? $got->{ $row->{output} } : $got;
    ok( defined $value && close_to( $value, $row->{value}, 1e-12, $scale ), "$label value" ) or diag("got $value, want $row->{value}");
    next if !defined $spec->{uncertain} || @{ $row->{gradient} } != @numbers;
    my @sd  = map { abs($_) * 1e-3 } @numbers;
    my $u   = Math::RiceMath::Pressure->can($name)->( @args, { std_dev => \@sd } );
    my $uv  = ref $got ? $u->{ $row->{output} } : $u;
    my $sum = 0;
    $sum += ( $row->{gradient}[$_] * $sd[$_] )**2 for 0 .. $#sd;
    ok( close_to( $uv->{value},   $row->{value}, 1e-12, $scale ), "$label uncertain value" );
    ok( close_to( $uv->{std_dev}, sqrt $sum,     1e-8,  0 ),      "$label standard deviation from the gradient" )
        or diag( "got $uv->{std_dev}, want " . sqrt $sum );
}
done_testing;
