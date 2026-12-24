module URI_Grammar

using AnotherParser
using ABNF

URI_GRAMMAR = BNFGrammar(:URI)

function __init__()
    AllGrammars[URI_GRAMMAR.name] = URI_GRAMMAR
    parser = Parser()
    note_nodes_to_debug(parser, AllGrammars[:ABNF], n -> true)
    matched, v, i, parser = AnotherParser.parse(AllGrammars[:ABNF]["rulelist"],
                                                read(joinpath(@__DIR__, "uri.abnf"), String);
                                                context=:URI,
                                                parser = parser,
                                                report_file = "uri_grammar_log.html")
    if !matched
        for pf in parser.parse_failures
            println(stderr, pf)
        end
        error("Parse failed at $i.")
    end
    @assert length(URI_GRAMMAR.derivations) == 36   "$(length(URI_GRAMMAR.derivations)) of 36 rules parsed."
    prefix = "uri_constructor_"
    for sym in names(URI_Grammar; all=true)
        val = getfield(URI_Grammar, sym)
        if !isa(val, Function)
            continue
        end
        if !startswith(string(sym), prefix)
            continue
        end
        # Add the function as the constructor of the corresponding
        # DerivationRule:
        rulename = SubString(string(sym), length(prefix))
        URI_GRAMMAR[rulename].constructor = val
    end
end

end # module URI_Grammar
