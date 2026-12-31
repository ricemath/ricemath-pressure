use 5.020;
use strict;
use warnings;
use ExtUtils::MakeMaker;

WriteMakefile(
    NAME             => 'Math::RiceMath::Pressure',
    VERSION_FROM     => 'lib/Math/RiceMath/Pressure.pm',
    ABSTRACT         => 'Pressure vessel and pipe formulas over the C library of ricemath-pressure',
    AUTHOR           => 'Kevin J. Rice <info@ricemath.com>',
    LICENSE          => 'mit',
    MIN_PERL_VERSION => '5.020',
    PREREQ_PM        => {
        'FFI::Platypus'  => '2.00',
        'FFI::CheckLib'  => 0,
        'Exporter'       => 0,
        'Scalar::Util'   => 0,
        'Carp'           => 0,
        'File::Basename' => 0,
        'File::Spec'     => 0,
    },
    TEST_REQUIRES => { 'Test2::V0' => 0, 'File::Temp' => 0, 'CPAN::Meta' => 0, 'File::Copy' => 0, 'File::Path' => 0, 'version' => 0 },
    META_MERGE    => {
        'meta-spec' => { version => 2 },

        # MakeMaker supplies mit from LICENSE; merge the alternative licence.
        license   => [qw(apache_2_0)],
        resources => {
            homepage   => 'https://ricemath.com',
            repository => {
                type => 'git',
                url  => 'https://github.com/ricemath/ricemath-pressure.git',
                web  => 'https://github.com/ricemath/ricemath-pressure',
            },
            bugtracker => { web => 'https://github.com/ricemath/ricemath-pressure/issues' },
        },
    },
    test => { TESTS => 't/*.t' },
);
