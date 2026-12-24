# Corw Rules from Appendix B1.

#        ALPHA          =  %x41-5A / %x61-7A   ; A-Z / a-z
DerivationRule(:ABNF, "ALPHA",
               RegexNode(r"[a-zA-Z]")
               ).constructor = substring_constructor_function


#        BIT            =  "0" / "1"
DerivationRule(:ABNF, "BIT",
               RegexNode(r"[0-1]")
               ).constructor = substring_constructor_function

#=
         CHAR           =  %x01-7F
                                ; any 7-bit US-ASCII character,
;  excluding NUL
=#
DerivationRule(:ABNF, "CHAR",
               Alternatives([ CharacterLiteral(Char(x)) for x in 1:0x7f ]...)
               ).constructor = substring_constructor_function

#=
        CR             =  %x0D
                                ; carriage return
=#
DerivationRule(:ABNF, "CR",
               CharacterLiteral(Char(0x0d))
               ).constructor = substring_constructor_function

#=
         CRLF           =  CR LF
                                ; Internet standard newline
=#
DerivationRule(:ABNF, "CRLF",
               #=
               Sequence(BNFRef(:ABNF, "CR"),
                        BNFRef(:ABNF, "LF"))
               =#
               # To support modern newlineon;y OSes, we make CR optional:
               Sequence(Repeat(BNFRef(:ABNF, "CR");
                               min=0, max=1),
                        BNFRef(:ABNF, "LF"))
               ).constructor = substring_constructor_function

#=
         CTL            =  %x00-1F / %x7F
                                ; controls
=#
DerivationRule(:ABNF, "CTL",
               Alternatives([ CharacterLiteral(Char(x)) for x in 0x00:0x1f ]...,
                            CharacterLiteral(Char(0x7f)))
               ).constructor = substring_constructor_function

#=
         DIGIT          =  %x30-39
                                ; 0-9
=#
DerivationRule(:ABNF, "DIGIT",
               RegexNode(r"[0-9]")
               ).constructor = substring_constructor_function

#=
         DQUOTE         =  %x22
                                ; " (Double Quote)
=#
DerivationRule(:ABNF, "DQUOTE",
               CharacterLiteral(Char(0x22)))

#=
         HEXDIG         =  DIGIT / "A" / "B" / "C" / "D" / "E" / "F"
=#
DerivationRule(:ABNF, "HEXDIG",
               Alternatives(BNFRef(:ABNF, "DIGIT"),
                            [ CharacterLiteral(c) for c in 'A':'F' ]...)
               ).constructor = substring_constructor_function

#=
         HTAB           =  %x09
                                ; horizontal tab
=#
DerivationRule(:ABNF, "HTAB",
               CharacterLiteral(Char(0x09))
               ).constructor = substring_constructor_function

#=
         LF             =  %x0A
                                ; linefeed
=#
DerivationRule(:ABNF, "LF",
               CharacterLiteral(Char(0x0a))
               ).constructor = substring_constructor_function

#=
         LWSP           =  *(WSP / CRLF WSP)
                                ; Use of this linear-white-space rule
                                ;  permits lines containing only white
                                ;  space that are no longer legal in
                                ;  mail headers and have caused
                                ;  interoperability problems in other
                                ;  contexts.
                                ; Do not use when defining mail
                                ;  headers and use with caution in
                                ;  other contexts.
=#
DerivationRule(:ABNF, "LWSP",
               Alternatives(BNFRef(:ABNF, "WSP"),
                            Sequence(BNFRef(:ABNF, "CRLF"),
                                     BNFRef(:ABNF, "WSP")))
               ).constructor = substring_constructor_function

#=
         OCTET          =  %x00-FF
                                ; 8 bits of data
=#
DerivationRule(:ABNF, "OCTET",
               Alternatives([ CharacterLiteral(Char(x)) for x in 0x00:0xff ]...)
               ).constructor = substring_constructor_function

#=
         SP             =  %x20
=#
DerivationRule(:ABNF, "SP",
               CharacterLiteral(Char(0x20))
               ).constructor = substring_constructor_function

#=
         VCHAR          =  %x21-7E
                                ; visible (printing) characters
=#
DerivationRule(:ABNF, "VCHAR",
               Alternatives([ CharacterLiteral(Char(x)) for x in 0x21:0x7e ]...)
               ).constructor = substring_constructor_function

#=
         WSP            =  SP / HTAB
                                ; white space
=#
DerivationRule(:ABNF, "WSP",
               Alternatives(BNFRef(:ABNF, "SP"),
                            BNFRef(:ABNF, "HTAB"))
               ).constructor = substring_constructor_function

