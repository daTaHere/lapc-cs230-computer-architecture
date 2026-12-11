#include <iostream>
#include <fstream>
#include <string>
#include "windows.h"
#include "CALatLong.h"

using namespace std;

#define IMAGE_SIZE 1000
#define FILE_NAME "foo.bmp"

// Based on CS230Week5A.cpp modifed for 1000 X 1000 matrix
class BitMap {
public:
	// refer to the Wikipedia entry for BMP file format:
	// https://en.wikipedia.org/wiki/BMP_file_format
	BITMAPFILEHEADER bmfh;
	BITMAPINFOHEADER bmih;
	char colorTable[1024];
	char bits[IMAGE_SIZE][IMAGE_SIZE] = { 0 };

	BitMap() {
		int i, j;
		bmfh.bfType = 0x4d42;
		bmfh.bfReserved1 = 0;
		bmfh.bfReserved2 = 0;
		bmfh.bfOffBits = sizeof(bmfh) + sizeof(bmih) + sizeof(colorTable);
		bmfh.bfSize = bmfh.bfOffBits + sizeof(bits);

		bmih.biSize = 40;
		bmih.biWidth = IMAGE_SIZE;
		bmih.biHeight = IMAGE_SIZE;
		bmih.biPlanes = 1;
		bmih.biBitCount = 8;
		bmih.biCompression = 0;
		bmih.biSizeImage = 0;
		bmih.biXPelsPerMeter = 2835; // magic number, see Wikipedia entry
		bmih.biYPelsPerMeter = 2835;
		bmih.biClrUsed = 256;
		bmih.biClrImportant = 0;

        // Initialize the member palette (black background).
        for (char& byte : colorTable) {
            byte = 0;
        }

        // Set Coast boarder color YELLOW
        j = 1 * 4;  // Yellow: blue = 0, green = 255, red = 255
        colorTable[j + 1] = 255;
        colorTable[j + 2] = 255;

        // Set Epicenters location color LIGHT GREEN
        j = 2 * 4;  // Light green: blue = 144, green = 238, red = 144
        colorTable[j] = 144;
        colorTable[j + 1] = 238;
        colorTable[j + 2] = 144;

	}

    //==============   Method Prototype   ===========================
    void drawCoastline();

};

//==============   Prototypes   ===========================
void plotLine(char bits[][IMAGE_SIZE],int x1, int y1, int x2, int y2);
bool isValid(int x0, int y0, int x1, int y1);

//==============**************   Main   **************===========================

int main() {

    // Moved this into a class because main was too cluttered
    BitMap bm;

    // create output object
	ofstream bmpOut(FILE_NAME, ios::out + ios::binary);
	if (!bmpOut) {
		cout << "...could not open file, ending.";
		return -1;
	}



	// draw line
	//plotLine(bm.bits, x0, y0, x1, y1);
    bm.drawCoastline();

    // Test quake marker at (x = 5, y = 346).
    for (int y = 343; y <= 349; ++y) {
        for (int x = 2; x <= 8; ++x) {
            bm.bits[y][x] = 2;
        }
    }

	// Write out the bit map.
	char* workPtr;
	workPtr = (char*)&bm.bmfh;
	bmpOut.write(workPtr, 14);
	workPtr = (char*)&bm.bmih;
	bmpOut.write(workPtr, 40);
	workPtr = &bm.colorTable[0];
	bmpOut.write(workPtr, sizeof(bm.colorTable));
	workPtr = &bm.bits[0][0];
	bmpOut.write(workPtr, sizeof(bm.bits));
	bmpOut.close();

	// Now let's look at our creation.
    string cmd = "mspaint ";
    cmd += FILE_NAME;
	system(cmd.c_str());
	return 0;
}


//***************************    Function definitions   *****************************

void BitMap::drawCoastline() {

    const double north = 34.500;
    const double south = 33.500;
    const double west = -118.500;
    const double east = -117.500;

    for (int i = 1; i < CALatLong_Count; ++i) {
        // Skip this pair if either endpoint is outside the map.


        if (CALatLong[i - 1][0] < south || CALatLong[i - 1][0] > north ||
            CALatLong[i - 1][1] < west || CALatLong[i - 1][1] > east ||
            CALatLong[i][0] < south || CALatLong[i][0] > north ||
            CALatLong[i][1] < west || CALatLong[i][1] > east) {
            continue;
        }

        int x0 = (CALatLong[i - 1][1] - west) * IMAGE_SIZE;
        int y0 = (CALatLong[i - 1][0] - south) * IMAGE_SIZE;
        int x1 = (CALatLong[i][1] - west) * IMAGE_SIZE;
        int y1 = (CALatLong[i][0] - south) * IMAGE_SIZE;

        // A point on the north or east edge can map to 1000.
        if (x0 == IMAGE_SIZE) x0 = IMAGE_SIZE - 1;
        if (y0 == IMAGE_SIZE) y0 = IMAGE_SIZE - 1;
        if (x1 == IMAGE_SIZE) x1 = IMAGE_SIZE - 1;
        if (y1 == IMAGE_SIZE) y1 = IMAGE_SIZE - 1;

        plotLine(bits, x0, y0, x1, y1);
    }
}

// Validate input range        ---------------------------------------------------------
bool isValid(int x0, int y0, int x1, int y1) {
    bool result = true;

    int inputs[4] = { x0, y0, x1, y1 };

    for (int value : inputs) {
        if (value < 0 || value >= IMAGE_SIZE) {
            cout << "Value " << value << " out of range, ending.\n";
            result = false;
        }
    }

    return result;
}

void plotLine(char bits[][IMAGE_SIZE], int x0, int y0, int x1, int y1) {
    const int dx = abs(x1 - x0);
    const int dy = abs(y1 - y0);
    const int stepX = (x0 < x1) ? 1 : -1;
    const int stepY = (y0 < y1) ? 1 : -1;
    int error = dx - dy;

    while (true) {
        bits[y0][x0] = 1;  // Palette index for the line

        if (x0 == x1 && y0 == y1) {
            break;
        }

        const int twiceError = 2 * error;

        if (twiceError >= -dy) {
            error -= dy;
            x0 += stepX;
        }

        if (twiceError <= dx) {
            error += dx;
            y0 += stepY;
        }
    }
}
