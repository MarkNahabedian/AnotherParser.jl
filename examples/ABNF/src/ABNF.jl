module ABNF

using AnotherParser

export ABNF_GRAMMAR, @ABNF_str

ABNF_GRAMMAR = BNFGrammar(:ABNF)

include("section_4.jl")
include("core_rules.jl")
include("7405-extensions.jl")

function __init__()
    AllGrammars[ABNF_GRAMMAR.name] = ABNF_GRAMMAR
end

function do_abnf_str(str::String, grammar_name::Symbol, source)
    # str is a raw string.  We might want to use \ escape sequences in it:
    str = unescape_string(str)
    if !haskey(AllGrammars, grammar_name)
        BNFGrammar(grammar_name)
    end
    abnf = AllGrammars[:ABNF]
    # How to set source location?  Do we need to include it in the
    # context?
    matched, v, i, parser = AnotherParser.parse(abnf["rulelist"], str;
                                                context=grammar_name)
    if matched
        return v
    else
        for pf in parser.parse_failures
            println(stderr, pf)
        end
        println(str)
        error("Parse failed at $i for \"$str\"")
    end
end

macro ABNF_str(str, grammar_name)
    grammar_name = Symbol(grammar_name)
    do_abnf_str(str, grammar_name, __source__)
end

end # module ABNF
