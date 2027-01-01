package PressureTest;
use strict;
use warnings;
use File::Basename qw(dirname);
use File::Spec;
use Exporter 'import';

our @EXPORT_OK = qw(require_repo read_lines repo_file reference_rows header_functions enum_option);

sub repo_file {
    my (@part) = @_;
    my $here = File::Spec->rel2abs( dirname(__FILE__) );      # perl/t/lib
    return File::Spec->catfile( $here, ( File::Spec->updir ) x 3, @part );
}

# Repository-only tests run in the gate, and skip in a standalone CPAN archive.
sub require_repo {
    return if -d repo_file('capi');
    require Test2::V0;
    Test2::V0::skip_all('repository sources are absent from the standalone CPAN archive');
    return;
}

sub read_lines {
    my ($path) = @_;
    open my $fh, '<:raw', $path or die "cannot read $path: $!";
    my @line = <$fh>;
    close $fh or die "close $path: $!";
    chomp @line;
    return @line;
}

# The reference rows of the finished languages, read in place from tests/data/*.tsv.
sub reference_rows {
    my @rows;
    for my $path ( sort glob repo_file( 'tests', 'data', '*.tsv' ) ) {
        my ( undef, @line ) = read_lines($path);
        for my $line (@line) {
            my @c = split /\t/, $line, -1;
            next if @c < 7;
            push @rows,
                {
                function => $c[0],
                case     => $c[1],
                option   => $c[2],
                inputs   => [ split /;/, $c[3] ],
                output   => $c[4],
                value    => $c[5],
                gradient => [ split /;/, $c[6] ]
                };
        }
    }
    return @rows;
}

# The functions of the C header: name => { propagate => 0|1 }. Settings and batch calls have their own coverage below.
sub header_functions {
    my %function;
    for my $line ( read_lines( repo_file( 'capi', 'include', 'ricemath_pressure.h' ) ) ) {
        next if $line !~ /\Aint32_t rm_pressure_(\w+)\(/;
        my $name = $1;
        next if $name =~ /\Asettings_/ || $name =~ /_(?:u|batch)\z/;
        if ( $name =~ s/_propagate\z// ) { $function{$name}{propagate} = 1 }
        else                             { $function{$name}{propagate} //= 0 }
    }
    return \%function;
}

# An enum member of the module for the word of a reference row: exact name, else the one member that contains it.
sub enum_option {
    my ( $class, $word ) = @_;
    my $members = $Math::RiceMath::Pressure::Functions::ENUMS{$class};
    return uc $word if exists $members->{ uc $word };
    my @hit = grep { index( $_, uc $word ) >= 0 } keys %{$members};
    die "no unique member of $class for $word" if @hit != 1;
    return $hit[0];
}

1;
