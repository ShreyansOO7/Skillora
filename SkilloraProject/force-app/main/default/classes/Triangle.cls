public class Triangle extends Shape {
    Decimal base;
    Decimal height;
    public Triangle(Decimal base, Decimal height) {
        this.base = base;
        this.height = height;
    }
    public override Decimal area() {
        return (base * height) / 2;
    }
}