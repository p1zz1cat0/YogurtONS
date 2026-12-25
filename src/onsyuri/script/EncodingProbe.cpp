/* -*- C++ -*-
 *
 *  EncodingProbe.cpp - Script encoding report for the Yoghourt launcher
 *
 *  Copyright (c) 2001-2018 Ogapee. All rights reserved.
 *            (c) 2014-2018 jh10001 <jh10001@live.cn>
 *            (c) 2022-2023 yurisizuku <https://github.com/YuriSizuku>
 *
 *  ogapee@aqua.dti2.ne.jp
 *
 *  This program is free software; you can redistribute it and/or modify
 *  it under the terms of the GNU General Public License as published by
 *  the Free Software Foundation; either version 2 of the License, or
 *  (at your option) any later version.
 *
 *  This program is distributed in the hope that it will be useful,
 *  but WITHOUT ANY WARRANTY; without even the implied warranty of
 *  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 *  GNU General Public License for more details.
 *
 *  You should have received a copy of the GNU General Public License
 *  along with this program; if not, write to the Free Software
 *  Foundation, Inc., 59 Temple Place, Suite 330, Boston, MA  02111-1307  USA
 */

#include "ScriptHandler.h"
#include "Utils.h"
#include "gbk2utf16.h"
#include "sjis2utf16.h"
#include <string>

int ScriptHandler::reportEncodingProbe( const char *path )
{
    // readScript joins file names to the path without a delimiter.
    std::string root = std::string( path ) + DELIMITER;
    if (readScript( root.data() ) != 0){
        utils::printInfo("ENCODING_PROBE container=none\n");
        return 1;
    }
    SJIS2UTF16 sjis;
    GBK2UTF16 gbk;
    sjis.init();
    gbk.init();
    struct Candidate { const char *name; const Coding2UTF16 *table; };
    const Candidate candidates[] = { {"utf8", NULL}, {"sjis", &sjis}, {"gbk", &gbk} };

    // Units are the non-ASCII characters drawGlyph would decode: two-byte pairs
    // looked up in the conversion table, or UTF-8 sequences (table NULL). ASCII
    // is left out because it renders the same under every candidate and would
    // only dilute the comparison. Unmapped units draw nothing; kana
    // (U+3040-U+30FF) is the evidence that separates a Japanese reading from a
    // Chinese one, since the GBK table maps nearly every Shift-JIS pair to some
    // Han character.
    for (const Candidate &candidate : candidates){
        int units = 0;
        int unmapped = 0;
        int kana = 0;
        for (int i = 0; i < script_buffer_length; ){
            unsigned char ch = (unsigned char)script_buffer[i];
            if (!candidate.table){
                if (ch < 0x80){ i += 1; continue; }
                int length = (ch & 0xe0) == 0xc0 ? 2
                           : (ch & 0xf0) == 0xe0 ? 3
                           : (ch & 0xf8) == 0xf0 ? 4 : 0;
                bool well_formed = length > 0 && i + length <= script_buffer_length;
                unsigned codepoint = length == 2 ? (ch & 0x1f) : length == 3 ? (ch & 0x0f) : (ch & 0x07);
                for (int k = 1; well_formed && k < length; k++){
                    unsigned char trail = (unsigned char)script_buffer[i + k];
                    if ((trail & 0xc0) != 0x80) well_formed = false;
                    codepoint = (codepoint << 6) | (trail & 0x3f);
                }
                units++;
                if (!well_formed){ unmapped++; i += 1; continue; }
                if (codepoint >= 0x3040 && codepoint <= 0x30ff) kana++;
                i += length;
            }
            else if (IS_TWO_BYTE(ch) && i + 1 < script_buffer_length){
                unsigned index = ((unsigned)ch << 8) | (unsigned char)script_buffer[i + 1];
                uint16_t unicode = candidate.table->conv2UTF16( (uint16_t)index );
                units++;
                if (unicode == 0) unmapped++;
                else if (unicode >= 0x3040 && unicode <= 0x30ff) kana++;
                i += 2;
            }
            else{
                i += 1;
            }
        }
        utils::printInfo("ENCODING_PROBE enc=%s container=%s units=%d unmapped=%d kana=%d\n",
                         candidate.name, container_name, units, unmapped, kana);
    }
    return 0;
}
