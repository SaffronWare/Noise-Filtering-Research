#pragma once

#include <iostream>
#include <fstream>
#include <string>
#include <stdexcept>
#include <glm/glm.hpp>

#include "Render.cuh"

namespace Exporter
{
	void RenderToPPM(const RenderData& rd, std::string path, uint32_t accum = 0, std::string secpath = "");
	int loadOldRenderWeight(std::string path);
	RenderData loadOldRender(std::string path);

};