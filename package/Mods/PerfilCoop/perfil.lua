love.filesystem.setIdentity("BalatroCoop")
assert(love.filesystem.getIdentity() == "BalatroCoop")
love.filesystem.write("perfil-coop.txt", love.filesystem.getSaveDirectory())
