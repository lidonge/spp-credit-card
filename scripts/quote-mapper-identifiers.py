# Quote the generated table and column names in the hand-written mapper SQL so that it also runs on PostgreSQL.
# The Spring target creates upper-case quoted identifiers; unquoted names fold to lower case on PostgreSQL.
# Usage: quote-mapper-identifiers.py FILE...  (edits in place; used on the staged copy only)
import re,sys
cols="networkId recordRef fileId recordType cardNumber authId accountId amount originalRef outcome direction businessDay debitCode creditCode categoryCode merchantName".split()
tabs="CLEARING_RECORD SETTLEMENT_RECORD GL_JOURNAL".split()
for p in sys.argv[1:]:
    s=open(p).read()
    out=[];i=0
    # split protecting #{..}, '..' and comments
    toks=re.split(r"(#\{[^}]*\}|'[^']*'|<!--.*?-->)",s,flags=re.S)
    for t in toks:
        if t.startswith(("#{","'","<!--")): out.append(t);continue
        for tb in tabs: t=re.sub(r'(?<![\w"])%s(?![\w"])'%tb,'"%s"'%tb,t)
        for c in cols:
            t=re.sub(r'(?<![\w".{])(?<!as )%s(?![\w"])'%c,'"%s"'%c.upper(),t)
        out.append(t)
    open(p,"w").write("".join(out))
