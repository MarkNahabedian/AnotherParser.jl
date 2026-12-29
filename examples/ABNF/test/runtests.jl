using AnotherParser
using ABNF
using Test

TEST_GRAMMAR = BNFGrammar(:TestGrammar)


@testset "test bin-val" begin
    matched, v, i, parser = AnotherParser.parse(ABNF_GRAMMAR["bin-val"],
                                                "b101010";
                                                context = :TestGrammar)
    @test matched == true
    @test i == 8
    @test v isa CharacterLiteral
    @test v.character == Char(42)
end


@testset "test dec-val" begin
    let
        matched, v, i, parser = AnotherParser.parse(ABNF_GRAMMAR["dec-val"],
                                                    "d123";
                                                    context = :TestGrammar)
        @test matched == true
        @test i == 5
        @test v isa CharacterLiteral
        @test v.character == Char(123)
    end
    let
        matched, v, i, parser = AnotherParser.parse(ABNF_GRAMMAR["dec-val"],
                                                    "d123-126";
                                                    context = :TestGrammar)
        @test matched == true
        @test i == 9
        @test v isa CharacterInSet
        @test v.chars == Set([ Char(x) for x in 123:126 ])
    end
    let
        matched, v, i, parser = AnotherParser.parse(ABNF_GRAMMAR["dec-val"],
                                                    "d123.126.128";
                                                    context = :TestGrammar)
        @test matched == true
        @test i == 13
        @test v isa CharacterInSet
        @test v.chars == Set([ Char(123), Char(126), Char(128) ])
    end    
end


@testset "test hex-val" begin
    matched, v, i, parser = AnotherParser.parse(ABNF_GRAMMAR["hex-val"],
                                                "x2A";
                                                context = :TestGrammar)
    @test matched == true
    @test i == 4
    @test v isa CharacterLiteral
    @test v.character == Char(0x2a)
end


@testset "test c-wsp" begin
    matched, v, i, parser = AnotherParser.parse(ABNF_GRAMMAR["c-wsp"],
                                                " ";
                                                context = :TestGrammar)
    @test matched == true
    @test i == 2
    @test v == " "
end


@testset "test quoted-string" begin
    let
        matched, v, i, parser = AnotherParser.parse(ABNF_GRAMMAR["char-val"],
                                                    "%s\"foo\"";
                                                    context = :TestGrammar)
        @test matched == true
        @test i == 8
        @test v isa StringLiteral
        @test v.str == "foo"
        @test v.case_sensitive == true
        @test v.str1 == "foo"
    end
    let
        matched, v, i, parser = AnotherParser.parse(ABNF_GRAMMAR["char-val"],
                                                    "%i\"fOO\"";
                                                    context = :TestGrammar)
        @test matched == true
        @test i == 8
        @test v isa StringLiteral
        @test v.str == "fOO"
        @test v.case_sensitive == false
        @test v.str1 == "foo"
    end
end


@testset "test rulename" begin
    matched, v, i, parser = AnotherParser.parse(ABNF_GRAMMAR["rulename"],
                                                "foo";
                                                context = :TestGrammar)
    @test matched == true
    @test i == 4
    @test v isa BNFRef
    @test v.grammar_name == :TestGrammar
    @test v.name == "foo"
end


@testset "test repeat counts" begin
    matched, v, i, parser = AnotherParser.parse(ABNF_GRAMMAR["repeat"],
                                                "1*5";
                                                context = :TestGrammar)
    @test matched == true
    @test i == 4
    @test v == (min=1, max=5)
    matched, v, i, parser = AnotherParser.parse(ABNF_GRAMMAR["repeat"], "3";
                                                context = :TestGrammar)
    @test matched == true
    @test i == 2
    @test v == (min=3, max=3)
    matched, v, i, parser = AnotherParser.parse(ABNF_GRAMMAR["repeat"], "1*";
                                                context = :TestGrammar)
    @test matched == true
    @test i == 3
    @test v == (min=1,)
    matched, v, i, parser = AnotherParser.parse(ABNF_GRAMMAR["repeat"], "*12",
                                                context = :TestGrammar)
    @test matched == true
    @test i == 4
    @test v == (max=12,)
end


@testset "test group" begin
    matched, v, i, parser = AnotherParser.parse(ABNF_GRAMMAR["group"],
                                                "(foo)";
                                                context = :TestGrammar)
    @test matched == true
    @test i == 6
    @test v isa BNFRef
    @test v.grammar_name == :TestGrammar
    @test v.name == "foo"
end


@testset "test repetition" begin
    let
        matched, v, i, parser = AnotherParser.parse(ABNF_GRAMMAR["repetition"],
                                                    "1*4foo";
                                                    context = :TestGrammar)
        @test matched == true
        @test i == 7
        @test v isa Repeat
        @test v.node isa BNFRef
        @test v.node.grammar_name == :TestGrammar
        @test v.node.name == "foo"
        @test v.min == 1
        @test v.max == 4
    end
    let
        matched, v, i, parser = AnotherParser.parse(ABNF_GRAMMAR["repetition"],
                                                    "foo";
                                                    context = :TestGrammar)
        @test matched == true
        @test i == 4
        @test v isa BNFRef
        @test v.grammar_name == :TestGrammar
        @test v.name == "foo"
    end
end


@testset "test option" begin
    matched, v, i, parser = AnotherParser.parse(ABNF_GRAMMAR["option"],
                                                "[foo]";
                                                context = :TestGrammar)
    @test matched == true
    @test i == 6
    @test v isa Repeat
    @test v.min == 0
    @test v.max == 1
    @test v.node isa BNFRef
    @test v.node.grammar_name == :TestGrammar
    @test v.node.name == "foo"
end


@testset "test concatenation" begin
    matched, v, i, parser = AnotherParser.parse(ABNF_GRAMMAR["concatenation"],
                                                "foo  \"bar\"";
                                                context = :TestGrammar)
    @test matched == true
    @test i == 11
    @test v isa Sequence
    @test length(v.elements) == 2
    @test v.elements[1] isa BNFRef
    @test v.elements[1].grammar_name == :TestGrammar
    @test v.elements[1].name == "foo"
    @test v.elements[2] isa StringLiteral
    @test v.elements[2].str == "bar"
end


@testset "test alternation" begin
    matched, v, i, parser = AnotherParser.parse(ABNF_GRAMMAR["alternation"],
                                                "foo / \"bar\"";
                                                context = :TestGrammar)
    @test matched == true
    @test i == 12
    @test v isa Alternatives
    @test length(v.alternatives) == 2
    @test v.alternatives[1] isa BNFRef
    @test v.alternatives[1].grammar_name == :TestGrammar
    @test v.alternatives[1].name == "foo"
    @test v.alternatives[2] isa StringLiteral
    @test v.alternatives[2].str == "bar"    
end


@testset "test group alternation" begin
    matched, v, i, parser = AnotherParser.parse(ABNF_GRAMMAR["group"],
                                    "(foo / \"bar\")";
                                    context = :TestGrammar)
    @test matched == true
    @test i == 14
    @test v isa Alternatives
    @test length(v.alternatives) == 2
    @test v.alternatives[1] isa BNFRef
    @test v.alternatives[1].grammar_name == :TestGrammar
    @test v.alternatives[1].name == "foo"
    @test v.alternatives[2] isa StringLiteral
    @test v.alternatives[2].str == "bar"
end


@testset "test @ABNF_str" begin
    v = ABNF"x = foo / bar\r\n"TestGrammar
    @test length(v) == 1
    @test v[1] isa DerivationRule
    @test v[1].grammar_name == :TestGrammar
    @test v[1].name == "x"
    @test v[1].lhs isa Alternatives
    @test length(v[1].lhs.alternatives) == 2
    @test v[1].lhs.alternatives[1] isa BNFRef
    @test v[1].lhs.alternatives[1].grammar_name == :TestGrammar
    @test v[1].lhs.alternatives[1].name == "foo"
    @test v[1].lhs.alternatives[2] isa BNFRef
    @test v[1].lhs.alternatives[2].grammar_name == :TestGrammar
    @test v[1].lhs.alternatives[2].name == "bar"
end

@testset "test reference integrity" begin
    @test check_references(AllGrammars[:ABNF]) == false
end

