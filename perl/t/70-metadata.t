use strict;
use warnings;
use Test2::V0;
use CPAN::Meta;
use version ();
use Math::RiceMath::Pressure;

SKIP: {
    skip 'META.json is generated when the distribution is built', 8 if !-f 'META.json';
    my $meta = CPAN::Meta->load_file('META.json');
    is( $meta->name, 'Math-RiceMath-Pressure', 'distribution name' );
    is(
        version->parse( $meta->version )->normal,
        version->parse($Math::RiceMath::Pressure::VERSION)->normal,
        'archive and module versions agree'
    );
    is( [ $meta->license ], [qw(mit apache_2_0)],                  'dual licence' );
    is( [ $meta->authors ], ['Kevin J. Rice <info@ricemath.com>'], 'author' );
    my $resources = $meta->resources;
    is( $resources->{homepage},        'https://ricemath.com',                                 'homepage' );
    is( $resources->{repository}{web}, 'https://github.com/ricemath/ricemath-pressure',        'repository' );
    is( $resources->{bugtracker}{web}, 'https://github.com/ricemath/ricemath-pressure/issues', 'bug tracker' );
    ok( !exists $meta->effective_prereqs->requirements_for( 'runtime', 'requires' )->as_string_hash->{'Alien::RiceMath'},
        'Alien is optional' );
}
done_testing;
