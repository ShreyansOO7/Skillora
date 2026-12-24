public class Rectangle extends Shape {
    Decimal length;
    Decimal breadth;
    public Rectangle(Decimal length, Decimal breadth) {
        this.length = length;
        this.breadth = breadth;
    }
    public override Decimal area() {
        return length * breadth;
    }
}