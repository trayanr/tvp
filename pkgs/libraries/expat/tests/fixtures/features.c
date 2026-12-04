#include <expat.h>
#include <stdio.h>
#include <string.h>

static int root_seen;
static int context_seen;

static void start(void *context, const XML_Char *name, const XML_Char **attributes) {
  const char *expected = "urn:tvp|root";
  XML_Parser parser = context;
  int offset, size;
  (void)attributes;
  for (size_t i = 0; i <= strlen(expected); ++i)
    if (name[i] != (XML_Char)expected[i]) return;
  root_seen = 1;
  context_seen = XML_GetInputContext(parser, &offset, &size) != NULL && size > 0;
}

int main(void) {
  int dtd = 0, namespaces = 0, character_size = 0;
  for (const XML_Feature *feature = XML_GetFeatureList();
       feature->feature != XML_FEATURE_END; ++feature) {
    if (feature->feature == XML_FEATURE_DTD) dtd = 1;
    if (feature->feature == XML_FEATURE_NS) namespaces = 1;
    if (feature->feature == XML_FEATURE_SIZEOF_XML_CHAR)
      character_size = (int)feature->value;
  }
  if (!dtd || !namespaces || character_size != sizeof(XML_Char)
      || sizeof(XML_Char) != EXPECTED_XML_CHAR_BYTES
      || sizeof(XML_GetCurrentByteIndex64(NULL)) < 8)
    return 1;
  XML_Parser parser = XML_ParserCreateNS(NULL, '|');
  if (!parser) return 2;
  XML_SetUserData(parser, parser);
  XML_SetElementHandler(parser, start, NULL);
  if (!XML_SetParamEntityParsing(parser, XML_PARAM_ENTITY_PARSING_ALWAYS)) return 3;
  const char *xml = "<root xmlns='urn:tvp'/>";
  int ok = XML_Parse(parser, xml, (int)strlen(xml), XML_TRUE) == XML_STATUS_OK;
  ok = ok && XML_GetCurrentByteIndex64(parser) >= 0
       && XML_GetCurrentLineNumber64(parser) == 1;
  XML_ParserFree(parser);
  if (!ok || !root_seen || !context_seen) return 4;
  puts("features");
  return 0;
}
