# Section 4 of RFC5234


#      rulelist       =  1*( rule / (*c-wsp c-nl) )
DerivationRule(:ABNF, "rulelist",
               Repeat(Alternatives(BNFRef(:ABNF, "rule"),
                                   Sequence(
                                       Repeat(BNFRef(:ABNF, "c-wsp")),
                                       BNFRef(:ABNF, "c-nl")));
                      min=1)
               ).constructor =
                   function (context::Symbol, input::AbstractString, from::Int, to::Int, value)
                       value
                   end


#=
         rule           =  rulename defined-as elements c-nl
                                ; continues if next line starts
                                ;  with white space
=#
# What should we do about the line continuation rule?  Do we need to
# do anything?  Do we modify the whitespace rules to include a
# newline if preseeded by whitespace?  Does c-wsp implement this?
#
# Section 2.2 of RFC5234 allows whitespace between the left margin and
# the text of a rule.  If we want to copy ABNF from other RFCs we need
# to ignore this whitespace.
DerivationRule(:ABNF, "rule",
               Sequence(Repeat(BNFRef(:ABNF, "c-wsp")),  # added to support indentation
                        BNFRef(:ABNF, "rulename"),
                        BNFRef(:ABNF, "defined-as"),
                        BNFRef(:ABNF, "elements"),
                        BNFRef(:ABNF, "c-nl"))
               ).constructor = function (context::Symbol, input::AbstractString, from::Int, to::Int, value)
                   # It's easier to unwrap the rulename here than
                   # rewrap it everywhere else.
                   popfirst!(value)       # leading whitespace.
                   rulename = value[1].name
                   lhs = value[3]
                   @assert rulename isa AbstractString "rulename = $rulename"
                   @assert lhs isa BNFNode
                   if value[2] == :new_definition
                       DerivationRule(context, rulename, lhs)
                   else
                       old_rule = AllGrammars[context][rulename]
                       new_rule = DerivationRule(context, rulename,
                                                 Alternatives(old_rule.lhs,
                                                              lhs;
                                                              add_to_grammar = false))
                       add_derivation(new_rule; replace=falsetrue)
                   end
               end


#         rulename       =  ALPHA *(ALPHA / DIGIT / "-")
DerivationRule(:ABNF, "rulename",
               Sequence(BNFRef(:ABNF, "ALPHA"),
                        Repeat(Alternatives(
                            BNFRef(:ABNF, "ALPHA"),
                            BNFRef(:ABNF, "DIGIT"),
                            CharacterLiteral('-'))))
               ).constructor = function (context::Symbol, input::AbstractString, from::Int, to::Int, value)
                   BNFRef(context, input[from:to])
               end


#=
       defined-as     =  *c-wsp ("=" / "=/") *c-wsp
                                ; basic rules definition and
                                ;  incremental alternatives
=#
DerivationRule(:ABNF, "defined-as",
               Sequence(Repeat(BNFRef(:ABNF, "c-wsp")),
                        Alternatives(CharacterLiteral('='),
                                     StringLiteral("=/")),
                        Repeat(BNFRef(:ABNF, "c-wsp")))
               ).constructor = function (context::Symbol, input::AbstractString, from::Int, to::Int, value)
                   if value[2] == "=/"
                       :alternative_definition
                   else
                       :new_definition
                   end
               end


#         elements       =  alternation *c-wsp
DerivationRule(:ABNF, "elements",
               Sequence(BNFRef(:ABNF, "alternation"),
                        Repeat(BNFRef(:ABNF, "c-wsp")))
               ).constructor = function (context::Symbol, input::AbstractString, from::Int, to::Int, value)
                   value[1]
               end


#         c-wsp          =  WSP / (c-nl WSP)
DerivationRule(:ABNF, "c-wsp",
               Alternatives(BNFRef(:ABNF, "WSP"),
                            Sequence(BNFRef(:ABNF, "c-nl"),
                                     BNFRef(:ABNF, "WSP")))
               ).constructor = substring_constructor_function


#=
         c-nl           =  comment / CRLF
                                ; comment or newline
=#
DerivationRule(:ABNF, "c-nl",
               Alternatives(BNFRef(:ABNF, "comment"),
                            BNFRef(:ABNF, "CRLF"))
               ).constructor = function (context::Symbol, input::AbstractString, from::Int, to::Int, value)
                   nothing
               end


#         comment        =  ";" *(WSP / VCHAR) CRLF
DerivationRule(:ABNF, "comment",
               Sequence(CharacterLiteral(';'),
                        Repeat(Alternatives(
                            BNFRef(:ABNF, "WSP"),
                            BNFRef(:ABNF, "VCHAR"))),
                        BNFRef(:ABNF, "CRLF"))
               ).constructor = function (context::Symbol, input::AbstractString, from::Int, to::Int, value)
                   nothing
               end


#=
         alternation    =  concatenation
                           *(*c-wsp "/" *c-wsp concatenation)
=#
DerivationRule(:ABNF, "alternation",
               Sequence(BNFRef(:ABNF, "concatenation"),
                        Repeat(
                            Sequence(
                                Repeat(BNFRef(:ABNF, "c-wsp")),
                                CharacterLiteral('/'),
                                Repeat(BNFRef(:ABNF, "c-wsp")),
                                BNFRef(:ABNF, "concatenation"))))
               ).constructor = function (context::Symbol, input::AbstractString, from::Int, to::Int, value)
                   if isempty(value[2])
                       value[1]
                   else
                       Alternatives(value[1],
                                    map(r -> r[4], value[2])...)
                   end
               end


#         concatenation  =  repetition *(1*c-wsp repetition)
DerivationRule(:ABNF, "concatenation",
               Sequence(BNFRef(:ABNF, "repetition"),
                        Repeat(Sequence(Repeat(BNFRef(:ABNF, "c-wsp");
                                               min=1),
                                        BNFRef(:ABNF, "repetition"))))
               ).constructor = function (context::Symbol, input::AbstractString, from::Int, to::Int, value)
                   if isempty(value[2])
                       value[1]
                   else
                       Sequence(value[1],
                                map(r -> r[2], value[2])...)
                   end
               end


#         repetition     =  [repeat] element
DerivationRule(:ABNF, "repetition",
               Sequence(Repeat(BNFRef(:ABNF, "repeat");
                               min=0, max=1),
                        BNFRef(:ABNF, "element"))
               ).constructor = function (context::Symbol, input::AbstractString, from::Int, to::Int, value)
                   if length(value[1]) > 0 && value[1][1] isa NamedTuple
                       println("*** $(value[1][1])")
                       Repeat(value[2];
                              value[1][1]...)
                   else
                       value[2]
                   end
               end


#         repeat         =  1*DIGIT / (*DIGIT "*" *DIGIT)
DerivationRule(:ABNF, "repeat",
               Alternatives(Repeat(BNFRef(:ABNF, "DIGIT"),
                                   min=1),
                            Sequence(Repeat(BNFRef(:ABNF, "DIGIT")),
                                     CharacterLiteral('*'),
                                     Repeat(BNFRef(:ABNF, "DIGIT"))))
               ).constructor = function (context::Symbol, input::AbstractString, from::Int, to::Int, value)
                   pairs = []
                   function val(key, x)
                       v = join(x)
                       if length(v) > 0
                           push!(pairs, key => Base.parse(Int, v))
                       end
                   end
                   if length(value) == 1
                       val(:min, value[1])
                       val(:max, value[1])
                   else length(value) == 3
                       val(:min, value[1])
                       val(:max, value[3])
                   end
                   NamedTuple(pairs)
               end


#=
         element        =  rulename / group / option /
                           char-val / num-val / prose-val
=#
DerivationRule(:ABNF, "element",
               Alternatives(
                   BNFRef(:ABNF, "rulename"),
                   BNFRef(:ABNF, "group"),
                   BNFRef(:ABNF, "option"),
                   BNFRef(:ABNF, "char-val"),
                   BNFRef(:ABNF, "num-val"),
                   BNFRef(:ABNF, "prose-val")))


#         group          =  "(" *c-wsp alternation *c-wsp ")"
DerivationRule(:ABNF, "group",
               Sequence(CharacterLiteral('('),
                        Repeat(BNFRef(:ABNF, "c-wsp")),
                        BNFRef(:ABNF, "alternation"),
                        Repeat(BNFRef(:ABNF, "c-wsp")),
                        CharacterLiteral(')'))
               ).constructor = function (context::Symbol, input::AbstractString, from::Int, to::Int, value)
                   value[3]
               end


#         option         =  "[" *c-wsp alternation *c-wsp "]"
DerivationRule(:ABNF, "option",
               Sequence(CharacterLiteral('['),
                        Repeat(BNFRef(:ABNF, "c-wsp")),
                        BNFRef(:ABNF, "alternation"),
                        Repeat(BNFRef(:ABNF, "c-wsp")),
                        CharacterLiteral(']'))
               ).constructor = function (context::Symbol, input::AbstractString, from::Int, to::Int, value)
                   Repeat(value[3];
                          min=0, max=1)
               end


#=
         char-val       =  DQUOTE *(%x20-21 / %x23-7E) DQUOTE
                                ; quoted string of SP and VCHAR
                                ;  without DQUOTE
# Redefined by RFC7405
=#

#         num-val        =  "%" (bin-val / dec-val / hex-val)
DerivationRule(:ABNF, "num-val",
               Sequence(CharacterLiteral('%'),
                        Alternatives(BNFRef(:ABNF, "bin-val"),
                                     BNFRef(:ABNF, "dec-val"),
                                     BNFRef(:ABNF, "hex-val")))
               ).constructor = function (context::Symbol, input::AbstractString, from::Int, to::Int, value)
                   value[2]
               end

function num_val(base, input, from, to)
    s = input[from:to]
    # Could contain a single -
    sp = split(s, "-")
    if length(sp) > 2
        error("More than one '-' in $s.")
    end
    if length(sp) == 2
        start = Base.parse(Int, sp[1]; base=base)
        finish = Base.parse(Int, sp[2]; base=base)
        return CharacterInSet([Char(x) for x in start:finish])
    end
    sp = split(s, ".")
    sp = map(str -> Char(Base.parse(Int, str; base=base)), sp)
    if length(sp) > 1
        return CharacterInSet(sp)
    end
    CharacterLiteral(Char(sp[1]))
end


#=
         bin-val        =  "b" 1*BIT
                           [ 1*("." 1*BIT) / ("-" 1*BIT) ]
                                ; series of concatenated bit values
                                ;  or single ONEOF range
=#
DerivationRule(:ABNF, "bin-val",
               Sequence(CharacterLiteral('b'),
                        Repeat(BNFRef(:ABNF, "BIT");
                               min=1),
                        Repeat(
                            Alternatives(
                                Repeat(Sequence(CharacterLiteral('.'),
                                                Repeat(BNFRef(:ABNF, "BIT");
                                                       min=1, max=1));
                                       min=1),
                                Sequence(CharacterLiteral('-'),
                                         Repeat(BNFRef(:ABNF, "BIT");
                                                min=1)));
                            min=0, max=1))
               ).constructor = function (context::Symbol, input::AbstractString, from::Int, to::Int, value)
                   num_val(2, input, from+1, to)
               end


#=
         dec-val        =  "d" 1*DIGIT
                           [ 1*("." 1*DIGIT) / ("-" 1*DIGIT) ]
=#
DerivationRule(:ABNF, "dec-val",
               Sequence(CharacterLiteral('d'),
                        Repeat(BNFRef(:ABNF, "DIGIT");
                               min=1),
                        Repeat(
                            Alternatives(
                                Repeat(
                                    Sequence(
                                        CharacterLiteral('.'),
                                        Repeat(BNFRef(:ABNF, "DIGIT");
                                               min=1));
                                    min=1),
                                Sequence(CharacterLiteral('-'),
                                         Repeat(BNFRef(:ABNF, "DIGIT");
                                                min=1)));
                            min=0, max=1))
               ).constructor = function (context::Symbol, input::AbstractString, from::Int, to::Int, value)
                   num_val(10, input, from+1, to)
               end


#=
         hex-val        =  "x" 1*HEXDIG
                           [ 1*("." 1*HEXDIG) / ("-" 1*HEXDIG) ]

=#
DerivationRule(:ABNF, "hex-val",
               Sequence(CharacterLiteral('x'),
                        Repeat(BNFRef(:ABNF, "HEXDIG");
                               min=1),
                        Repeat(
                            Alternatives(
                                Repeat(
                                    Sequence(CharacterLiteral('.'),
                                             Repeat(BNFRef(:ABNF, "HEXDIG");
                                                    min=1));
                                    min=1, max=1),
                                Sequence(CharacterLiteral('-'),
                                         Repeat(BNFRef(:ABNF, "HEXDIG");
                                                min=1))
                            );
                            min=0, max=1))
               ).constructor = function (context::Symbol, input::AbstractString, from::Int, to::Int, value)
                   num_val(16, input, from+1, to)
               end


#=
        prose-val      =  "<" *(%x20-3D / %x3F-7E) ">"
                                ; bracketed string of SP and VCHAR
                                ;  without angles
                                ; prose description, to be used as
                                ;  last resort
=#
DerivationRule(:ABNF, "prose-val",
               Sequence(
                   CharacterLiteral('<'),
                   Repeat(Alternatives(
                       [ CharacterLiteral(Char(x)) for x in 0x20:0x3d ]...,
                       [ CharacterLiteral(Char(x)) for x in 0x3f:0x7e ]...
                           )),
                   CharacterLiteral('>'))
               ).constructor = function (context::Symbol, input::AbstractString, from::Int, to::Int, value)
                   error("prose-val not implemented.")
               end

