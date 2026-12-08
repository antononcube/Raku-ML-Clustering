#!/usr/bin/env raku
use v6.d;

#use lib <. lib>;

use Data::Generators;
use Data::Reshapers;
use Data::Summarizers;
use Data::TypeSystem;
use ML::Clustering;
use Math::DistanceFunctions;
use ML::TriesWithFrequencies;
use ML::SparseMatrixRecommender;
use Mathematica::Serializer;
use Text::Plot;

# ========================================================================================================================
say '=' x 120;

my @funcNames = Math::DistanceFunctionish.known-distance-function-specs();
say @funcNames;

#say trie-create-by-split(@funcNames).shrink.form;

my @allChars = @funcNames>>.comb.&flatten.sort.unique;
say @allChars;

my @data = @funcNames.map({ $_ X |$_>>.comb }).&flatten(max-level=>1).map({ %(Phrase => $_[0], Char => $_[1]) });
my @data2 = cross-tabulate(@data, 'Phrase', 'Char');

say to-pretty-table(@data2);

say deduce-type(@data2);

my @data3 = complete-column-names(@data2>>.value, missing-value => 0);

say @data3;

my %clRes = find-clusters(@data3.map({ $_.sort({ $_.key })>>.value }), 12, distance-function => 'Euclidean', prop => 'All');

.say for %clRes<IndexClusters>.map({ @data2[|$_]>>.key });

# Clustering like this won't work since -- currently -- ML::Clustering works with numerical vectors.
# Hence, cross-tabulation of the words has to be done.
#`[
say find-clusters(
        @funcNames.map({ [$_, ] }), 5,
        distance-function => -> $n1, $n2 { say (:$n1, :$n2); ($n1[0].comb (&) $n2[0].comb).elems / $n1[0].chars },
        learning-parameter => 0);
]

# say find-clusters(@funcNames>>.comb, 5, distance-function => -> @n1, @n2 { (@n1 (&) @n2).elems / @n1.elems });

# ========================================================================================================================
say '=' x 120;
say 'Make the recommender';
say '-' x 120;

my $smr = ML::SparseMatrixRecommender.new();

my @data5 = @data.map({ %( Item => $_<Phrase>, TagType => 'Char', Value => $_<Char>, Weight => 1) }).Array;

#say to-pretty-table(@data5.head(6));

$smr.create-from-long-form(
        @data5,
        item-column-name => "Item",
        tag-type => 'TagType',
        tag-column-name => 'Value',
        weight-column-name => 'Weight',
        :!add-tag-types-to-column-names
        );

#$smr.take-M.print();

#`[
$smr
        .recommend-by-profile('BrayCurtis'.comb.List, 12)
        .join-across(@data5, 'Item')
        .echo-value(with => &say, as => &to-pretty-table);
]

# ========================================================================================================================

my @cls = |find-clusters($smr.take-M.Array, 5, prop => 'IndexClusters');

for @cls.kv -> $i, @c {
    say "Cluster $i";
    say $smr.take-M.row-names[@c].raku
}