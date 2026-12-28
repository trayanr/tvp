# Graph prefixes are exact. A base's bootstrap tools belong to that base,
# whereas bootstrapStages contains the private construction sequence.
{
  packages = "canonical";
  variants = "variants";
  compositions = "composition";
  bases = "bases";
  components = "bases";
  bootstrap = "bases";
  consumers = "bases";
  bootstrapVariants = "construction";
  bootstrapBases = "construction";
  bootstrapComponents = "construction";
  bootstrapStages = "construction";
  bootstrapConsumers = "construction";
  tools = "tools";
  checks = "checks";
  smoke = "smoke";
}
