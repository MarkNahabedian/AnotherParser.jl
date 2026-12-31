using AnotherParser
using AnotherParser: exhausted, parse
using Test
using Logging

@testset "Test exhausted" begin
    @test exhausted("12345", 5, 6) == false
    @test exhausted("12345", 6, 7) == true
    @test exhausted("12345", 3, 4) == false
    @test exhausted("12345", 5, 4) == true
end

@testset "test EndOfInput" begin
    node = EndOfInput()
    let
        p = Parser()
        matched, v, i, p2 = parse(node, "abcd";
                                  index = 1, parser = p)
        @test p === p2
        @test matched == false
        @test v == nothing
        @test i == 1
        @test p.parse_failures == Set{ParseFailure}([
            ParseFailure(1, node, "input not exhausted")
        ])
    end
    let
        p = Parser()
        matched, v, i, p2 = parse(node, "abcd";
                                  index = 3, finish = 2, parser = p)
        @test p === p2
        if !matched
            @warn("parse_failed", p.parse_failures)
        end
        @test matched == true
        @test v == nothing
        @test i == 3
    end
    let
        p = Parser()
        matched, v, i, p2 = parse(node, "abcd";
                                  parser = p, index = 5)
        @test p === p2
        if !matched
            @warn("parse_failed", p.parse_failures)
        end
        @test matched == true
        @test v == nothing
        @test i == 5
    end
end

@testset "test CharacterLiteral" begin
    let
        p = Parser()
        matched, v, i, p2 = parse(CharacterLiteral('z'), "abzd";
                                  parser = p, index = 3)
        @test p === p2
        if !matched
            @warn("parse_failed", p.parse_failures)
        end
        @test matched == true
        @test i == 4
        @test v == 'z'
    end
    let
        p = Parser()
        node = CharacterLiteral('z')
        matched, v, i, p2 = parse(node, "abzd"; index = 2, parser = p)
        @test p === p2
        @test matched == false
        @test i == 2
        @test p.parse_failures == Set{ParseFailure}([
            ParseFailure(2, node, "b doesn't match 'z'")
        ])
    end
    let
        p = Parser()
        node = CharacterLiteral('z')
        matched, v, i, p2 = parse(node, "abzd"; index = 5, parser = p)
        @test p === p2
        @test matched == false
        @test i == 5
        @test v == nothing
        @test p.parse_failures == Set{ParseFailure}([
            ParseFailure(5, node, "input exhausted")
        ])
    end
    let
        p = Parser()
        node = CharacterLiteral('z')
        matched, v, i, p2 = parse(node, "abzd"; index = 4, finish = 3,
                                  parser = p)
        @test p === p2
        @test matched == false
        @test i == 4
        @test v == nothing
        @test p.parse_failures == Set{ParseFailure}([
            ParseFailure(4, node, "input exhausted")
        ])
    end
end

@testset "test CharacterInSet" begin
    let
        p = Parser()
        matched, v, i, p2 = parse(CharacterInSet(['a', 'y', 'z']),
                                  "abzd"; parser = p)
        @test p === p2
        if !matched
            @warn("parse_failed", p.parse_failures)
        end
        @test matched == true
        @test i == 2
        @test v == 'a'
    end
    let
        p = Parser()
        node = CharacterInSet(['a', 'b', 'c'])
        matched, v, i, p2 = parse(node, "zbcd"; parser = p)
        @test p === p2
        @test matched == false
        @test i == 1
        @test v == nothing
        @test p.parse_failures == Set{ParseFailure}([
            ParseFailure(1, node, "z not in character set")
        ])
    end
end

@testset "test CharacterSatisfiesPredicate" begin
    predicate = c -> c in "abc"
    node = CharacterSatisfiesPredicate(predicate)
    let
        p = Parser()
        matched, v, i, p2 = parse(node, "abcd"; parser = p)
        @test p === p2
        if !matched
            @warn("parse_failed", p.parse_failures)
        end
        @test matched == true
        @test i == 2
        @test v == 'a'        
    end
    let
        p = Parser()
        matched, v, i, p2 = parse(node, "zbcd"; parser = p)
        @test p === p2
        @test matched == false
        @test i == 1
        @test v == nothing
        @test p.parse_failures == Set{
            ParseFailure}([
                ParseFailure(1, node, "z doesn't satisfy predicate")
            ])
    end
end

@testset "test StringLiteral" begin
    let
        p = Parser()
        matched, v, i, p2 = parse(StringLiteral(""), "abcd";
                                  parser = p)
        @test p === p2
        if !matched
            @warn("parse_failed", p.parse_failures)
        end
        @test matched == true
        @test v == ""
        @test i == 1
    end
    let
        p = Parser()
        matched, v, i, p2 = parse(StringLiteral("abc"), "abcd";
                                  parser = p)
        @test p === p2
        if !matched
            @warn("parse_failed", p.parse_failures)
        end
        @test matched == true
        @test i == 4
        @test v == "abc"
    end
    let
        p = Parser()
        node = StringLiteral("abc")
        matched, v, i, p2 = parse(node, "abcd"; parser = p, index = 2)
        @test p === p2
        @test matched == false
        @test i == 2
        @test v == nothing
        @test p.parse_failures == Set{
            ParseFailure}([
                ParseFailure(2, node, "no match")
            ])
    end
    let
        p = Parser()
        node = StringLiteral("bcd")
        matched, v, i, p2 = parse(node, "abcd";
                                  parser = p, index = 2, finish = 3)
        @test p === p2
        @test matched == false
        @test i == 2
        @test v == nothing
        @test p.parse_failures == Set{ParseFailure}([
            ParseFailure(2, node, "end of string to match exceeds 3")
        ])
    end
    let
        p = Parser()
        matched, v, i, p2 = parse(Sequence(StringLiteral("bcd"),
                                           StringLiteral("efg")),
                                  "abcdefghi"; index = 2, finish = 7,
                                  parser = p)
        @test p === p2
        if !matched
            @warn("parse_failed", p.parse_failures)
        end
        @test matched == true
        @test i == 8
        @test v == ["bcd", "efg"]
    end
    let
        p = Parser()
        matched, v, i, p2 = parse(StringLiteral("abCd", true),
                                  "ABCD";
                                  parser = p)
        @test p === p2
        @test matched == false
    end
    # Case insensitivity:
    let
        p = Parser()
        matched, v, i, p2 = parse(StringLiteral("abCd", false),
                                  "ABCD";
                                  parser = p)
        @test p === p2
        if !matched
            @warn("parse_failed", p.parse_failures)
        end
        @test matched == true
        @test i == 5
        # Preserve the input case.  A constructor function can convert it.
        @test v == "ABCD"
    end
    # Test when there are larger characters encoded in Julia's
    # standard UTF-8:
    let
        input = "abcd" * Char(0x1F4A9) * "efghi"
        seek = SubString(input, 1, 9)
        let
            p = Parser()
            matched, v, i, p2 = parse(StringLiteral(seek), input; parser = p)
            @test p == p2
            if !matched
                @warn("parse_failed", p.parse_failures)
            end
            @test matched == true
            @test i == 10
            @test v == seek
            i
            p = Parser()
            matched, v, i, p2 = parse(StringLiteral("fghi"), input;
                                      index = i, parser = p)
            @test p === p2
            @test matched == true
            @test i == 14
            @test v == "fghi"
        end
    end
end

@testset "test RegexNode" begin
    let
        matched, v, i, _ = parse(RegexNode(r"$"), "")
        @test matched
        @test v.match == ""
        @test i == 1
    end
    let
        p = Parser()
        matched, v, i, p2 = parse(RegexNode(r"[a-z]+"), "abcd123";
                              parser = p, index = 2)
        @test p === p2
        if !matched
            @warn("parse_failed", p.parse_failures)
        end
        @test matched == true
        @test i == 5
        @test v.match == "bcd"
    end
    let
        @info "RegexNode 2"
        p = Parser()
        node = RegexNode(r"[a-z]+")
        matched, v, i, p2 = parse(node, "a1bcd123"; parser = p, index = 2)
        @test p === p2
        @test matched == false
        @test i == 2
        @test v == nothing
        @test p.parse_failures == Set{ParseFailure}([
            ParseFailure(2, node, "match starts at 3 not at 2")
        ])
    end
end

@testset "test Sequence" begin
    let
        p = Parser()
        matched, v, i, p2 = parse(Sequence(CharacterLiteral('a'),
                                           CharacterLiteral('b'),
                                           CharacterLiteral('c')),
                                  "abcd"; parser = p)
        @test p === p2
        if !matched
            @warn("parse_failed", p.parse_failures)
        end
        @test matched == true
        @test v == ['a', 'b', 'c']
        @test i == 4
    end
    let
        p = Parser()
        node = Sequence(CharacterLiteral('a'),
                        CharacterLiteral('b'),
                        CharacterLiteral('c'))
        matched, v, i, p2 = parse(node, "aBcd"; parser = p)
        @test p === p2
        @test matched == false
        @test v == nothing
        @test i == 1
        @test p.parse_failures == Set{ParseFailure}([
            ParseFailure(2, node.elements[2], "B doesn't match 'b'")
        ])
    end
end

@testset "test Alternatives" begin
    let
        p = Parser()
        matched, v, i, p2 = parse(Alternatives(CharacterLiteral('a'),
                                               CharacterLiteral('b'),
                                               CharacterLiteral('c')),
                                  "abcd"; parser = p)
        @test p === p2
        if !matched
            @warn("parse_failed", p.parse_failures)
        end
        @test matched == true
        @test v == 'a'
        @test i == 2
    end
    let
        @info "Alternatives 2"
        p = Parser()
        cla = CharacterLiteral('a')
        clb = CharacterLiteral('b')
        clc = CharacterLiteral('c')
        node = Alternatives(cla, clb, clc)
        matched, v, i, p2 = parse(node, "Abcd"; parser = p)
        @test p === p2
        @test matched == false
        @test v == nothing
        @test i == 1
        @test p.parse_failures == Set{ParseFailure}([
            ParseFailure(1, cla, "A doesn't match 'a'"),
            ParseFailure(1, clb, "A doesn't match 'b'"),
            ParseFailure(1, clc, "A doesn't match 'c'")
        ])
    end
end

@testset "Recursive alternatives" begin
    grammar = BNFGrammar(:RecursiveAlternatives)

    # An empty prefix can lead back to the same rule at the same index.
    cycle = DerivationRule(grammar, "cycle",
                           Alternatives(Empty(),
                                        Sequence(Empty(), BNFRef(grammar, "cycle"))))
    parser = Parser()
    @test_throws "infinite recursion" parse(cycle, ""; parser = parser)
    @test isempty(parser.pending_parses)

    # Recursing after consuming input and ending on an empty match is valid.
    spaces = DerivationRule(grammar, "spaces",
                            Alternatives(Sequence(CharacterLiteral(' '),
                                                  BNFRef(grammar, "spaces")),
                                         Empty()))
    matched, v, i, p = parse(spaces, "  x")
    @test matched
    @test v == [' ', [' ', nothing]]
    @test i == 3
    @test isempty(p.parse_failures)

    # Both references try the same rule at the same position. The failure
    # discarded by Alternatives must still be reported outside it.
    a = CharacterLiteral('a')
    DerivationRule(grammar, "a", a)
    choice = Alternatives(BNFRef(grammar, "a"), Empty())
    matched, _, _, p = parse(Sequence(choice, BNFRef(grammar, "a")), "b")
    @test !matched
    @test only(p.parse_failures).failing_node === a

    # A fence can narrow the input without changing the starting index.
    nonempty = Excluding(EndOfInput(), Empty())
    fenced = EndFenced(BNFRef(grammar, "bounded"), "!")
    bounded = DerivationRule(grammar, "bounded",
                             Alternatives(EndOfInput(), Sequence(nonempty, fenced)))
    @test recognize1(bounded, "!") == (true, [nothing, nothing], 1)
end

@testset "test Repeat" begin
    let
        p = Parser()
        matched, v, i, p2 = parse(Repeat(CharacterLiteral('a')),
                                  ""; parser = p)
        @test p === p2
        if !matched
            @warn("parse_failed", p.parse_failures)
        end
        @test matched == true
        @test v == []
        @test i == 1
    end
    let
        p = Parser()
        node = Repeat(CharacterLiteral('a'); min=1)
        matched, v, i, p2 = parse(node, ""; parser = p)
        @test p === p2
        @test matched == false
        @test v == nothing
        @test i == 1
        @test p.parse_failures == Set{ParseFailure}([
            ParseFailure(1, node, "only 0 matches, < 1"),
            ParseFailure(1, node.node, "input exhausted")
        ])
    end
    let
        p = Parser()
        matched, v, i, p2 = parse(Repeat(CharacterLiteral('a')),
                                  "aaa"; parser = p)
        @test p === p2
        if !matched
            @warn("parse_failed", p.parse_failures)
        end
        @test matched == true
        @test v == ['a', 'a', 'a']
        @test i == 4
    end
    let
        p = Parser()
        matched, v, i, p2 = parse(Repeat(CharacterLiteral('a')),
                                  "aaab"; parser = p)
        @test p === p2
        if !matched
            @warn("parse_failed", p.parse_failures)
        end
        @test matched == true
        @test v == ['a', 'a', 'a']
        @test i == 4
    end
    let
        p = Parser()
        matched, v, i, p2 = parse(Repeat(CharacterLiteral('a'); max=2),
                                  "aaab"; parser = p)
        @test p === p2
        if !matched
            @warn("parse_failed", p.parse_failures)
        end
        @test matched == true
        @test v == ['a', 'a']
        @test i == 3
    end
end


TestGrammar1 = BNFGrammar(:TestGrammar1)

DerivationRule(TestGrammar1, "stringOfAs",
               Repeat(CharacterLiteral('A'), min=1))

@testset "test debug logging" begin
    logger = TestLogger()
    parser = Parser()
    node = TestGrammar1["stringOfAs"]
    input = "AAAb"
    note_nodes_to_debug(parser, TestGrammar1, node -> true)
    @test length(parser.debug_bnfnodes) == length(TestGrammar1.uid_index)
    with_logger(logger) do
        matched, v, i, p2 = parse(node, input; parser = parser)
        @test parser === p2
        @test matched == true
        @test v == [ 'A', 'A', 'A' ]
        @test i == 4
    end
    @test length(logger.logs) == 12
    AnotherParser.process_and_report_parser_debug_log(parser, node, input, logger,
                                                      joinpath(@__DIR__, "test_stringOfAs.html"))
end


#=
Not yet tested above:

 BNFRef
 Constructor
 DerivationRule
 Empty
 Excluding

=#


include("test_note_BNFNode_location.jl")


# Test example grammars:

using Pkg

include("../examples/SemVer/test_SemVerBNF.jl")

Pkg.develop(path="../examples/BNFExample")
Pkg.test("BNFExample")

include("../examples/Arithmetic/test_arithmetic_grammar.jl")

Pkg.develop(path="../examples/XMLExample")
Pkg.test("XMLExample")

