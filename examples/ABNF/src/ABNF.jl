module ABNF

using AnotherParser

export ABNF_GRAMMAR

ABNF_GRAMMAR = BNFGrammar(:ABNF)

include("section_4.jl")
include("core_rules.jl")
include("7405-extensions.jl")

function __init__()
    AllGrammars[ABNF_GRAMMAR.name] = ABNF_GRAMMAR
end

end # module ABNF
