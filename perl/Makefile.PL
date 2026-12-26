use strict;
use warnings;
use ExtUtils::MakeMaker;

WriteMakefile(
    NAME             => 'Math::RiceMath::Pressure',
    VERSION_FROM     => 'lib/Math/RiceMath/Pressure.pm',
    ABSTRACT         => 'Pressure vessel and pipe formulas over the C library of ricemath-pressure',
    LICENSE          => 'open_source',
    MIN_PERL_VERSION => '5.016',
    PREREQ_PM        => { 'FFI::Platypus' => '2.00', 'Exporter' => 0, 'Scalar::Util' => 0 },
    TEST_REQUIRES    => { 'Test2::V0'     => 0, 'File::Temp' => 0 },
    test             => { TESTS           => 't/*.t' },
);
